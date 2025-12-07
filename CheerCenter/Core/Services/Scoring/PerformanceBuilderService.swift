import CoreData

enum AttemptKey: Hashable {
    case team(Skill)
    case athlete(Skill, Athlete)
    case group(Skill, StuntGroup)

    static func == (lhs: AttemptKey, rhs: AttemptKey) -> Bool {
        switch (lhs, rhs) {
        case (.team(let s1), .team(let s2)): return s1 == s2
        case (.athlete(let s1, let a1), .athlete(let s2, let a2)): return s1 == s2 && a1 == a2
        case (.group(let s1, let g1), .group(let s2, let g2)): return s1 == s2 && g1 == g2
        default: return false
        }
    }

    func hash(into hasher: inout Hasher) {
        switch self {
        case .team(let s):
            hasher.combine(0)
            hasher.combine(s)
        case .athlete(let s, let a):
            hasher.combine(1)
            hasher.combine(s)
            hasher.combine(a)
        case .group(let s, let g):
            hasher.combine(2)
            hasher.combine(s)
            hasher.combine(g)
        }
    }
}

/// A service responsible for building skill performance data for a practice session.
struct PerformanceBuilderService {

    /// Builds a list of all attempted performances based on routine skills, run-thru type, and attendance. // swiftlint:disable:this function_body_length
    static func buildAttemptedPerformances(
        allRoutineSkills: [Skill],
        runThruType: RunThruType,
        selectedSections: Set<String>,
        attendance: [NSManagedObjectID: AttendanceStatus],
        excludedSkills: [NSManagedObjectID: Set<NSManagedObjectID>],
        selectedSkills: Set<NSManagedObjectID>
    ) -> [AttemptKey: SkillPerformanceData] {

        func isIncluded(_ skill: Skill) -> Bool {
            // If specific skills are selected, use that as the primary filter
            if !selectedSkills.isEmpty {
                return selectedSkills.contains(skill.objectID)
            }

            // Fallback to legacy logic if no specific skills selected (e.g. "Full Out" button if we kept it)
            // Or just return false if we want to force selection.
            // For now, let's keep the legacy logic as a fallback or if "Select All" wasn't used but "Full Out" was.
            // But wait, the UI now only has the tree view.
            // If the user selects nothing, it should probably be empty.
            // But "Full Out" might be a "Select All" shortcut in the UI.
            // Let's rely on selectedSkills being populated by the UI buttons.
            return selectedSkills.contains(skill.objectID)
        }

        func isBuildingSkill(_ skill: Skill) -> Bool {
            SkillType.type(for: skill) == .stunting
        }
        func athleteIsPresent(_ athlete: Athlete) -> Bool {
            attendance[athlete.objectID] == .present
        }
        func groupIsAvailable(_ group: StuntGroup) -> Bool {
            getStuntGroupMembers(group).allSatisfy { athleteIsPresent($0) }
        }

        var result: [AttemptKey: SkillPerformanceData] = [:]
        for skill in allRoutineSkills where isIncluded(skill) {
            if isBuildingSkill(skill) {
                if let groups = skill.stuntGroups as? Set<StuntGroup>, !groups.isEmpty {
                    for group in groups where groupIsAvailable(group) {
                        let key = AttemptKey.group(skill, group)
                        result[key] = SkillPerformanceData(skill: skill, stuntGroup: group)
                    }
                } else {
                    let key = AttemptKey.team(skill)
                    result[key] = SkillPerformanceData(skill: skill, athlete: nil, stuntGroup: nil)
                }
            } else {
                if let athletes = skill.athletes as? Set<Athlete>, !athletes.isEmpty {
                    for athlete in athletes where athleteIsPresent(athlete) {
                        // Check if this specific skill is excluded for this athlete
                        if let exclusions = excludedSkills[athlete.objectID],
                            exclusions.contains(skill.objectID)
                        {
                            continue
                        }

                        let key = AttemptKey.athlete(skill, athlete)
                        result[key] = SkillPerformanceData(skill: skill, athlete: athlete)
                    }
                } else {
                    let key = AttemptKey.team(skill)
                    result[key] = SkillPerformanceData(skill: skill, athlete: nil, stuntGroup: nil)
                }
            }
        }
        return result
    }

    /// Applies mistake reports to the set of attempted performances.
    static func applyMistakes(
        allAttempted: [AttemptKey: SkillPerformanceData], mistakes: [MistakeReport]
    ) -> [SkillPerformanceData] {
        var merged = allAttempted
        for mistake in mistakes {
            let key = mistake.attemptKey
            var updated =
                merged[key]
                ?? SkillPerformanceData(
                    skill: mistake.skill, athlete: mistake.athlete, stuntGroup: mistake.stuntGroup)
            updated.status = mistake.mistakeType
            updated.deduction = mistake.deduction
            merged[key] = updated
        }
        return Array(merged.values)
    }
}
