import CoreData

enum AttemptKey: Hashable {
    case team(NSManagedObjectID)
    case athlete(NSManagedObjectID, NSManagedObjectID) // skill, athlete
    case group(NSManagedObjectID, NSManagedObjectID)   // skill, stuntGroup
}

/// A service responsible for building skill performance data for a practice session.
struct PerformanceBuilderService {
    
    /// Builds a list of all attempted performances based on routine skills, run-thru type, and attendance.
    static func buildAttemptedPerformances(
        allRoutineSkills: [NSManagedObject],
        runThruType: RunThruType,
        selectedSections: Set<String>,
        attendance: [NSManagedObjectID: AttendanceStatus]
    ) -> [AttemptKey: SkillPerformanceData] {
        
        func isIncluded(_ skill: NSManagedObject) -> Bool {
            switch runThruType {
            case .fullOut: return true
            case .tumblingOnly: return SkillType.type(for: skill) == .tumbling
            case .stuntsOnly: return isBuildingSkill(skill)
            case .sectionsSelect:
                let section = skill.value(forKey: "sectionName") as? String ?? ""
                return selectedSections.contains(section)
            }
        }

        func isBuildingSkill(_ skill: NSManagedObject) -> Bool {
            SkillType.type(for: skill) == .stunting
        }

        func athleteIsPresent(_ athlete: NSManagedObject) -> Bool {
            attendance[athlete.objectID] == .present
        }

        func groupIsAvailable(_ group: NSManagedObject) -> Bool {
            getStuntGroupMembers(group).allSatisfy { athleteIsPresent($0) }
        }
        
        var result: [AttemptKey: SkillPerformanceData] = [:]
        for skill in allRoutineSkills where isIncluded(skill) {
            if isBuildingSkill(skill) {
                if let groups = skill.value(forKey: "stuntGroups") as? NSSet, !groups.allObjects.isEmpty {
                    for group in groups.compactMap({ $0 as? NSManagedObject }) where groupIsAvailable(group) {
                        let key = AttemptKey.group(skill.objectID, group.objectID)
                        result[key] = SkillPerformanceData(skill: skill, stuntGroup: group)
                    }
                } else {
                    let key = AttemptKey.team(skill.objectID)
                    result[key] = SkillPerformanceData(skill: skill)
                }
            } else {
                if let athletes = skill.value(forKey: "athletes") as? NSSet, !athletes.allObjects.isEmpty {
                    for athlete in athletes.compactMap({ $0 as? NSManagedObject }) where athleteIsPresent(athlete) {
                        let key = AttemptKey.athlete(skill.objectID, athlete.objectID)
                        result[key] = SkillPerformanceData(skill: skill, athlete: athlete)
                    }
                } else {
                    let key = AttemptKey.team(skill.objectID)
                    result[key] = SkillPerformanceData(skill: skill)
                }
            }
        }
        return result
    }

    /// Applies mistake reports to the set of attempted performances.
    static func applyMistakes(allAttempted: [AttemptKey: SkillPerformanceData], mistakes: [MistakeReport]) -> [SkillPerformanceData] {
        var merged = allAttempted
        for mistake in mistakes {
            let key = mistake.attemptKey
            var updated = merged[key] ?? SkillPerformanceData(skill: mistake.skill, athlete: mistake.athlete, stuntGroup: mistake.stuntGroup)
            updated.status = mistake.mistakeType
            updated.deduction = mistake.deduction
            merged[key] = updated
        }
        return Array(merged.values)
    }
}