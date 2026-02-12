import SwiftUI

struct AthletePathSelector: View {
    let allSkills: [Skill]
    let attendanceStatuses: [Athlete: AttendanceStatus]
    @Binding var selectedAthlete: Athlete?
    @Binding var selectedSkill: Skill?

    // Extract unique athletes from all skills
    var allAthletes: [Athlete] {
        let athletes = allSkills.reduce(into: Set<Athlete>()) { result, skill in
            if let skillAthletes = skill.athletes as? Set<Athlete> {
                result.formUnion(skillAthletes)
            }
        }
        return Array(athletes).sorted { ($0.name ?? "") < ($1.name ?? "") }
    }

    var athleteSkills: [Skill] {
        guard let athlete = selectedAthlete else { return [] }
        return allSkills.filter { skill in
            if let athletes = skill.athletes as? Set<Athlete> {
                return athletes.contains(athlete)
            }
            return false
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            AthletePicker("Select Athlete", selection: $selectedAthlete, athletes: allAthletes)

            if selectedAthlete != nil {
                SkillPicker(
                    "Select Skill (Optional)", selection: $selectedSkill, skills: athleteSkills)
            }
        }
    }
}
