import CoreData
import SwiftUI

// MARK: - Mistake Type Selector

struct MistakeTypeSelector: View {
    @Binding var selectedMistakeType: PerformanceStatus?

    private var mistakeTypes: [PerformanceStatus] {
        [
            .athleteFall,
            .majorAthleteFall,
            .buildingBobble,
            .buildingFall,
            .majorBuildingFall,
            .multipleIssues,
        ]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Type of mistake:")
                .font(.subheadline)
                .fontWeight(.medium)

            Picker("Mistake Type", selection: $selectedMistakeType) {
                Text("Choose mistake type...").tag(nil as PerformanceStatus?)
                ForEach(mistakeTypes, id: \.self) { mistakeType in
                    HStack {
                        Text(mistakeType.rawValue)
                        Spacer()
                        Text("\(mistakeType.recommendedDeduction, specifier: "%.2f") pts")
                            .foregroundColor(.secondary)
                    }
                    .tag(mistakeType as PerformanceStatus?)
                }
            }
            .pickerStyle(MenuPickerStyle())
            .frame(maxWidth: CGFloat.infinity, alignment: Alignment.leading)
        }
    }
}

// MARK: - Skill Selector

struct SkillSelector: View {
    let allSkills: [Skill]
    @Binding var selectedMistakeType: PerformanceStatus?
    @Binding var selectedSkill: Skill?

    private var filteredSkills: [Skill] {
        guard let mistakeType = selectedMistakeType else { return allSkills }

        let applicableTypes = mistakeType.applicableSkillTypes

        return allSkills.filter { skill in
            let skillType = SkillType.type(for: skill)
            return applicableTypes.contains(skillType)
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Skill with mistake:")
                .font(.subheadline)
                .fontWeight(.medium)

            Picker("Select Skill", selection: $selectedSkill) {
                Text("Choose a skill...").tag(nil as Skill?)
                ForEach(filteredSkills, id: \.objectID) { skill in
                    let skillName = skill.name ?? "Unknown"
                    Text(skillName).tag(skill as Skill?)
                }
            }
            .pickerStyle(MenuPickerStyle())
            .frame(maxWidth: CGFloat.infinity, alignment: Alignment.leading)
            .onChange(of: selectedMistakeType) { _, _ in
                // Clear selected skill if it's no longer in the filtered list
                if let skill = selectedSkill,
                    !filteredSkills.contains(where: { $0.objectID == skill.objectID })
                {
                    selectedSkill = nil
                }
            }
        }
    }
}

// MARK: - Local Helpers

// SkillType enum is now defined in the main AddPracticeSessionView.swift file
// to avoid duplication and compilation conflicts.

// Preview removed due to iOS version compatibility
