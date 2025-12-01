import CoreData
import SwiftUI

struct AthleteParticipationView: View {
    let athlete: Athlete
    let allSkills: [Skill]
    @Binding var excludedSkills: [NSManagedObjectID: Set<NSManagedObjectID>]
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
                        }
                    }
                }
            }
            .navigationTitle("Participation: \(athlete.name ?? "Athlete")")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }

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
        excludedSkills[athlete.objectID]?.contains(skill.objectID) ?? false
    }

    private func excludeSkill(_ skill: Skill) {
        var currentExclusions = excludedSkills[athlete.objectID] ?? []
        currentExclusions.insert(skill.objectID)
        excludedSkills[athlete.objectID] = currentExclusions
    }

    private func includeSkill(_ skill: Skill) {
        var currentExclusions = excludedSkills[athlete.objectID] ?? []
        currentExclusions.remove(skill.objectID)
        if currentExclusions.isEmpty {
            excludedSkills.removeValue(forKey: athlete.objectID)
        } else {
            excludedSkills[athlete.objectID] = currentExclusions
        }
    }
}
