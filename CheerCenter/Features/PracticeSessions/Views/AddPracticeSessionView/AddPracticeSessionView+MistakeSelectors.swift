import CoreData
import SwiftUI

// MARK: - Mistake Type Selector

struct MistakeTypeSelector: View {
    @Binding var selectedMistakeType: PerformanceStatus?

    private var mistakeTypes: [PerformanceStatus] {
        PerformanceStatus.allCases.filter { $0 != .hit && $0 != .notAttempted }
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
    let allSkills: [NSManagedObject]
    @Binding var selectedMistakeType: PerformanceStatus?
    @Binding var selectedSkill: NSManagedObject?

    private var filteredSkills: [NSManagedObject] {
        guard let mistakeType = selectedMistakeType else { return [] }
        if mistakeType == .athleteFall || mistakeType == .majorAthleteFall {
            return allSkills.filter { skill in
                let skillType = SkillType.type(for: skill)
                return skillType == .tumbling
            }
        }
        return allSkills
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Skill with mistake:")
                .font(.subheadline)
                .fontWeight(.medium)
            
            Picker("Select Skill", selection: $selectedSkill) {
                Text("Choose a skill...").tag(nil as NSManagedObject?)
                ForEach(filteredSkills, id: \.objectID) { skill in
                    let skillName = skill.value(forKey: "name") as? String ?? "Unknown Skill"
                    Text(skillName).tag(skill as NSManagedObject?)
                }
            }
            .pickerStyle(MenuPickerStyle())
            .frame(maxWidth: CGFloat.infinity, alignment: Alignment.leading)
        }
    }
}

// MARK: - Local Helpers

// SkillType enum is now defined in the main AddPracticeSessionView.swift file
// to avoid duplication and compilation conflicts.

// Preview removed due to iOS version compatibility
