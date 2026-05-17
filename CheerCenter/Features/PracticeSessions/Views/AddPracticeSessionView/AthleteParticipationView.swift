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
                            Button(action: {
                                if isExcluded(skill) {
                                    includeSkill(skill)
                                } else {
                                    excludeSkill(skill)
                                }
                            }) {
                                HStack {
                                    let isIncluded = !isExcluded(skill)
                                    Image(systemName: isIncluded ? "checkmark.circle.fill" : "circle")
                                        .foregroundColor(isIncluded ? AppConfiguration.Colors.primary : .gray)
                                        .font(.title3)
                                        .accessibilityHidden(true)
                                        .frame(minWidth: 44, minHeight: 44)

                                    Text(skill.name ?? "Unknown Skill")
                                        .foregroundColor(.primary)
                                    Spacer()
                                }
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityElement(children: .combine)
                            .accessibilityLabel(skill.name ?? "Unknown Skill")
                            .accessibilityAddTraits(!isExcluded(skill) ? [.isButton, .isSelected] : [.isButton])
                            .accessibilityHint("Include or exclude this athlete from performing this skill")
                        }
                    }
                }
            }
            .navigationTitle("Participation: \(athlete.name ?? "Athlete")")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        dismiss()
                    }
                    .fontWeight(.bold)
                }
            }
        }
        .presentationDetents([.medium, .large])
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

        // ⚡ Bolt: Single pass aggregation instead of Dictionary(grouping:) + map + sorted
        var result: [ParticipationGroupedSkills] = []
        var currentSectionName: String?
        var currentSkills: [Skill] = []

        for skill in sorted {
            let sectionName = skill.sectionName ?? "Unassigned"
            if currentSectionName != sectionName {
                if let name = currentSectionName, !currentSkills.isEmpty {
                    // Skills are already sorted by name within the section due to the initial sort
                    result.append(ParticipationGroupedSkills(name: name, skills: currentSkills))
                }
                currentSectionName = sectionName
                currentSkills = [skill]
            } else {
                currentSkills.append(skill)
            }
        }

        if let name = currentSectionName, !currentSkills.isEmpty {
            result.append(ParticipationGroupedSkills(name: name, skills: currentSkills))
        }

        return result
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
