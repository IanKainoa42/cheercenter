import SwiftUI

struct StuntGroupPathSelector: View {
    let allSkills: [Skill]
    @Binding var selectedStuntGroup: StuntGroup?
    @Binding var selectedSkill: Skill?
    let attendanceStatuses: [Athlete: AttendanceStatus]

    // Extract unique stunt groups from all skills
    var allStuntGroups: [StuntGroup] {
        let groups = allSkills.reduce(into: Set<StuntGroup>()) { result, skill in
            if let skillGroups = skill.stuntGroups as? Set<StuntGroup> {
                result.formUnion(skillGroups)
            }
        }
        return Array(groups).sorted { ($0.name ?? "") < ($1.name ?? "") }
    }

    var groupSkills: [Skill] {
        guard let group = selectedStuntGroup else { return [] }
        return allSkills.filter { skill in
            if let groups = skill.stuntGroups as? Set<StuntGroup> {
                return groups.contains(group)
            }
            return false
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            StuntGroupPicker(
                "Select Stunt Group", selection: $selectedStuntGroup, stuntGroups: allStuntGroups)

            if selectedStuntGroup != nil {
                SkillPicker(
                    "Select Skill (Optional)", selection: $selectedSkill, skills: groupSkills)
            }
        }
    }
}
