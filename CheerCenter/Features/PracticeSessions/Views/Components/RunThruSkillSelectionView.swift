import CoreData
import SwiftUI

struct RunThruSkillSelectionView: View {
    let allSkills: [Skill]
    @Binding var selectedSkills: Set<NSManagedObjectID>

    // Group skills by section
    private var groupedSkills: [(name: String, skills: [Skill])] {
        let grouped = Dictionary(grouping: allSkills) { $0.sectionName ?? "Unassigned" }
        return grouped.map { (key, value) in
            (name: key, skills: value.sorted { ($0.name ?? "") < ($1.name ?? "") })
        }.sorted { $0.name < $1.name }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Select Skills")
                .font(.subheadline)
                .fontWeight(.medium)

            // Quick Action Buttons
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    Button("Select All") {
                        selectAll()
                    }
                    .buttonStyle(.bordered)

                    Button("Deselect All") {
                        deselectAll()
                    }
                    .buttonStyle(.bordered)

                    Button("All Tumbling") {
                        selectByType(.tumbling)
                    }
                    .buttonStyle(.bordered)

                    Button("All Stunts") {
                        selectByType(.stunting)
                    }
                    .buttonStyle(.bordered)
                }
                .padding(.bottom, 4)
            }

            // Tree View
            List {
                ForEach(groupedSkills, id: \.name) { group in
                    SwiftUI.Section {
                        ForEach(group.skills, id: \.objectID) { skill in
                            HStack {
                                Text(skill.name ?? "Unnamed Skill")
                                Spacer()
                                if selectedSkills.contains(skill.objectID) {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundColor(.blue)
                                } else {
                                    Image(systemName: "circle")
                                        .foregroundColor(.gray)
                                }
                            }
                            .contentShape(Rectangle())
                            .onTapGesture {
                                toggleSelection(for: skill)
                            }
                        }
                    } header: {
                        HStack {
                            Text(group.name)
                            Spacer()
                            Button(action: { toggleSection(group.skills) }) {
                                Text(isSectionSelected(group.skills) ? "Deselect" : "Select")
                                    .font(.caption)
                            }
                        }
                    }
                }
            }
        }
        .listStyle(.plain)
        .frame(height: 300)  // Limit height or make flexible
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color.secondary.opacity(0.2), lineWidth: 1)
        )
    }


// MARK: - Helpers

private func toggleSelection(for skill: Skill) {
    if selectedSkills.contains(skill.objectID) {
        selectedSkills.remove(skill.objectID)
    } else {
        selectedSkills.insert(skill.objectID)
    }
}

private func selectAll() {
    selectedSkills = Set(allSkills.map { $0.objectID })
}

private func deselectAll() {
    selectedSkills.removeAll()
}

private func selectByType(_ type: SkillType) {
    let skillsToSelect = allSkills.filter { SkillType.type(for: $0) == type }
    for skill in skillsToSelect {
        selectedSkills.insert(skill.objectID)
    }
}

private func toggleSection(_ skills: [Skill]) {
    let skillIDs = skills.map { $0.objectID }
    let allSelected = skillIDs.allSatisfy { selectedSkills.contains($0) }

    if allSelected {
        // Deselect all in section
        for id in skillIDs {
            selectedSkills.remove(id)
        }
    } else {
        // Select all in section
        for id in skillIDs {
            selectedSkills.insert(id)
        }
    }
}

private func isSectionSelected(_ skills: [Skill]) -> Bool {
    skills.allSatisfy { selectedSkills.contains($0.objectID) }
}
    }
