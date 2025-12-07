import CoreData
import SwiftUI

struct RunThruSkillSelectionView: View {
    let allSkills: [Skill]
    @Binding var selectedSkills: Set<Skill>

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
            VStack(alignment: .leading, spacing: 0) {
                ForEach(groupedSkills, id: \.name) { group in
                    // Section Header
                    HStack {
                        Text(group.name)
                            .font(.headline)
                            .foregroundColor(.secondary)
                        Spacer()
                        Button(action: { toggleSection(group.skills) }) {
                            Text(isSectionSelected(group.skills) ? "Deselect" : "Select")
                                .font(.caption)
                                .fontWeight(.medium)
                        }
                    }
                    .padding(.vertical, 8)
                    .padding(.horizontal, 4)
                    .background(Color.gray.opacity(0.1))

                    // Skills in Section
                    ForEach(group.skills, id: \.objectID) { skill in
                        VStack(spacing: 0) {
                            HStack {
                                Text(skill.name ?? "Unnamed Skill")
                                    .foregroundColor(.primary)
                                Spacer()
                                if selectedSkills.contains(skill) {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundColor(.blue)
                                } else {
                                    Image(systemName: "circle")
                                        .foregroundColor(.gray)
                                }
                            }  // End HStack
                            .padding(.vertical, 12)
                            .padding(.horizontal, 4)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                toggleSelection(for: skill)
                            }

                            Divider()
                        }  // End VStack
                    }
                }
            }
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(Color.secondary.opacity(0.2), lineWidth: 1)
            )
        }
    }

    // MARK: - Helpers

    private func toggleSelection(for skill: Skill) {
        if selectedSkills.contains(skill) {
            selectedSkills.remove(skill)
        } else {
            selectedSkills.insert(skill)
        }
    }

    private func selectAll() {
        selectedSkills = Set(allSkills)
    }

    private func deselectAll() {
        selectedSkills.removeAll()
    }

    private func selectByType(_ type: SkillType) {
        let skillsToSelect = allSkills.filter { SkillType.type(for: $0) == type }
        for skill in skillsToSelect {
            selectedSkills.insert(skill)
        }
    }

    private func toggleSection(_ skills: [Skill]) {
        let allSelected = skills.allSatisfy { selectedSkills.contains($0) }

        if allSelected {
            // Deselect all in section
            for skill in skills {
                selectedSkills.remove(skill)
            }
        } else {
            // Select all in section
            for skill in skills {
                selectedSkills.insert(skill)
            }
        }
    }

    private func isSectionSelected(_ skills: [Skill]) -> Bool {
        skills.allSatisfy { selectedSkills.contains($0) }
    }
}
