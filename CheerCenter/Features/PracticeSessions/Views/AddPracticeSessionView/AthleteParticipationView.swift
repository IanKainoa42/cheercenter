import CoreData
import SwiftUI

struct AthleteParticipationView: View {
    let athlete: Athlete
    let allSkills: [Skill]
    @Binding var excludedSkills: [Athlete: Set<Skill>]
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                ForEach(groupedSkills, id: \.name) { group in
                    SwiftUI.Section(header: Text(group.name)) {
                        ForEach(group.skills, id: \.objectID) { skill in
                            Toggle(
                                isOn: Binding(
                                    get: { !isExcluded(skill) },
                                    set: { include in
                                        if include {
                                            includeSkill(skill)
                                        } else {
                                            excludeSkill(skill)
                                        }
                                    }
                                )
                            ) {
                                Text(skill.name ?? "Unknown Skill")
                            }
                            .accessibilityHint("Include or exclude this athlete from performing this skill")
                        }
                    }
                }
            }
            .navigationTitle("Participation: \(athlete.name ?? "Athlete")")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        dismiss()
                    }
                    .fontWeight(.bold)
                }
            }
        }
    }

    // ... (ParticipationGroupedSkills logic remains same)

    private struct ParticipationGroupedSkills {
        let name: String
        let skills: [Skill]
    }

    private var groupedSkills: [ParticipationGroupedSkills] {
        let sorted = allSkills.sorted { lhs, rhs in
            if lhs.sectionOrder != rhs.sectionOrder {
                return lhs.sectionOrder < rhs.sectionOrder
            }
            let leftName = (lhs.sectionName ?? lhs.name ?? "").lowercased()
            let rightName = (rhs.sectionName ?? rhs.name ?? "").lowercased()
            if leftName == rightName {
                return (lhs.name ?? "") < (rhs.name ?? "")
            }
            return leftName < rightName
        }

        let groups = Dictionary(grouping: sorted) { $0.sectionName ?? "Unassigned" }

        return groups.map { key, value in
            ParticipationGroupedSkills(
                name: key, skills: value.sorted { ($0.name ?? "") < ($1.name ?? "") })
        }.sorted { lhs, rhs in
            (lhs.skills.first?.sectionOrder ?? 0) < (rhs.skills.first?.sectionOrder ?? 0)
                || (lhs.skills.first?.sectionOrder == rhs.skills.first?.sectionOrder
                    && lhs.name < rhs.name)
        }
    }

    private func isExcluded(_ skill: Skill) -> Bool {
        excludedSkills[athlete]?.contains(skill) ?? false
    }

    private func excludeSkill(_ skill: Skill) {
        var currentExclusions = excludedSkills[athlete] ?? []
        currentExclusions.insert(skill)
        excludedSkills[athlete] = currentExclusions
    }

    private func includeSkill(_ skill: Skill) {
        var currentExclusions = excludedSkills[athlete] ?? []
        currentExclusions.remove(skill)
        if currentExclusions.isEmpty {
            excludedSkills.removeValue(forKey: athlete)
        } else {
            excludedSkills[athlete] = currentExclusions
        }
    }
}
