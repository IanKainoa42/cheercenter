import CoreData

enum AttemptKey: Hashable {
    case team(NSManagedObjectID)
    case athlete(NSManagedObjectID, NSManagedObjectID) // skill, athlete
    case group(NSManagedObjectID, NSManagedObjectID)   // skill, stuntGroup
}

/// A service responsible for building skill performance data for a practice session.
struct PerformanceBuilderService {
    
    /// Builds a list of all attempted performances based on routine skills, run-thru type, and attendance. // swiftlint:disable:this function_body_length
    static func buildAttemptedPerformances(
        allRoutineSkills: [NSManagedObject],
        runThruType: RunThruType,
        selectedSections: Set<String>,
        attendance: [NSManagedObjectID: AttendanceStatus]
    ) -> [AttemptKey: SkillPerformanceData] {
        
        func isIncluded(_ skill: NSManagedObject) -> Bool {
            switch runThruType {
            case .fullOut: return true // All skills are included
            case .tumblingOnly: return SkillType.type(for: skill as! Skill) == .tumbling // Only tumbling skills
            case .stuntsOnly: return isBuildingSkill(skill as! Skill) // Only stunt/toss skills
            case .sectionsSelect:
                let section = (skill as! Skill).sectionName ?? ""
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
            // Assuming getStuntGroupMembers is updated to return [Athlete]
            getStuntGroupMembers(group as! StuntGroup).allSatisfy { athleteIsPresent($0) }
        }
        
        var result: [AttemptKey: SkillPerformanceData] = [:]
        for skill in allRoutineSkills where isIncluded(skill) {
            if isBuildingSkill(skill as! Skill) {
                if let groups = (skill as! Skill).stuntGroups as? Set<StuntGroup>, !groups.isEmpty {
                    for group in groups where groupIsAvailable(group) {
                        let key = AttemptKey.group(skill.objectID, group.objectID)
                        result[key] = SkillPerformanceData(skill: skill, stuntGroup: group)
                    }
                } else {
                    let key = AttemptKey.team(skill.objectID)
                    result[key] = SkillPerformanceData(skill: skill, athlete: nil, stuntGroup: nil)
                }
            } else {
                if let athletes = (skill as! Skill).athletes as? Set<Athlete>, !athletes.isEmpty {
                    for athlete in athletes where athleteIsPresent(athlete) {
                        let key = AttemptKey.athlete(skill.objectID, athlete.objectID)
                        result[key] = SkillPerformanceData(skill: skill, athlete: athlete)
                    }
                } else {
                    let key = AttemptKey.team(skill.objectID)
                    result[key] = SkillPerformanceData(skill: skill, athlete: nil, stuntGroup: nil)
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