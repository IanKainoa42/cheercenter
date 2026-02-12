import SwiftUI

struct SkillPathSelector: View {
    let allSkills: [Skill]
    let mistakeType: PerformanceStatus?
    @Binding var selectedSkill: Skill?
    @Binding var selectedAthlete: Athlete?
    @Binding var selectedStuntGroup: StuntGroup?
    let attendanceStatuses: [Athlete: AttendanceStatus]

    var filteredSkills: [Skill] {
        if let type = mistakeType {
            return allSkills.filter { type.applicableSkillTypes.contains(SkillType.type(for: $0)) }
        }
        return allSkills
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SkillPicker("Select Skill", selection: $selectedSkill, skills: filteredSkills)

            if let skill = selectedSkill {
                // If skill is stunting, show Stunt Group or Athlete picker depending on context
                // For simplicity, we'll allow both but prioritize what makes sense

                if SkillType.type(for: skill) == .stunting {
                    // Show Stunt Group Picker if available
                    if let groups = skill.stuntGroups as? Set<StuntGroup>, !groups.isEmpty {
                        StuntGroupPicker(
                            "Select Stunt Group (Optional)", selection: $selectedStuntGroup,
                            stuntGroups: Array(groups).sorted { ($0.name ?? "") < ($1.name ?? "") })
                    }
                }

                // Always show Athlete picker for individual context
                // Filter athletes to those assigned to the skill
                if let athletes = skill.athletes as? Set<Athlete>, !athletes.isEmpty {
                    AthletePicker(
                        "Select Athlete (Optional)", selection: $selectedAthlete,
                        athletes: Array(athletes).sorted { ($0.name ?? "") < ($1.name ?? "") })
                }
            }
        }
    }
}
