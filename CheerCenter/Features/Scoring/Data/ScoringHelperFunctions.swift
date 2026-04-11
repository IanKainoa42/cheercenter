import CheerRulesKit
import Foundation

// MARK: - Helper Functions

/// Process skills with common filtering and mapping logic
func processSkills<T>(
    from skills: [SkillSnapshot],
    classifier: (String) -> Bool,
    createSkill: (SkillSnapshot) -> T
) -> [T] {
    skills
        .filter { !$0.name.isEmpty && classifier($0.name) }
        .map(createSkill)
}

/// Calculate remaining DoD points for guidance generation
func calculateRemainingDoD(currentDoD: Double) -> Double {
    let baseDoD =
        currentDoD > ScoringConstants.highDoDThreshold
        ? ScoringConstants.highDoDThreshold
        : currentDoD > ScoringConstants.mediumDoDThreshold
            ? ScoringConstants.mediumDoDThreshold
            : currentDoD > ScoringConstants.lowDoDThreshold ? ScoringConstants.lowDoDThreshold : 0
    return currentDoD - baseDoD
}

/// Calculate max participation (athletes or groups) for a skill type across all sections
func calculateMaxParticipation(
    skillsBySection: [String: [SkillSnapshot]],
    classifier: (String) -> Bool,
    countGroups: Bool = false
) -> Int {
    var maxParticipation = 0
    for (_, skills) in skillsBySection {
        let categorySkills = skills.filter { classifier($0.name) }
        let count: Int
        if countGroups {
            var tempCount = 0
            for skill in categorySkills where skill.stuntGroupHasMembers { tempCount += 1 }
            count = tempCount
        } else {
            count =
                categorySkills.reduce(into: Set<String>()) { set, skill in
                    set.formUnion(skill.athleteIDs)
                }.count
        }
        maxParticipation = max(maxParticipation, count)
    }
    return maxParticipation
}

/// Calculate max synchronization (same skill in same section)
func calculateMaxSync(
    skillsBySection: [String: [SkillSnapshot]],
    classifier: (String) -> Bool
) -> Int {
    var maxSync = 0
    for (_, skills) in skillsBySection {
        var athletesByName: [String: Set<String>] = [:]
        for skill in skills where classifier(skill.name) { athletesByName[skill.name, default: []].formUnion(skill.athleteIDs) }
        for (_, athletes) in athletesByName {
            let athletesInSameSkill = athletes.count
            maxSync = max(maxSync, athletesInSameSkill)
        }
    }
    return maxSync
}

/// Calculate distinct skills performed by at least 'most' groups/athletes
func calculateDistinctSkillsByMost(
    skillsBySection: [String: [SkillSnapshot]],
    classifier: (String) -> Bool,
    mostRequired: Int,
    countGroups: Bool = false
) -> Int {
    var maxDistinctSkills = 0
    for (_, skills) in skillsBySection {
        var sectionDistinctSkills = 0

        // ⚡ Bolt: Single pass aggregation instead of Dictionary(grouping:)
        var countByName: [String: Int] = [:]
        var athletesByName: [String: Set<String>] = [:]

        for skill in skills where classifier(skill.name) {
            if countGroups {
                if skill.stuntGroupHasMembers { countByName[skill.name, default: 0] += 1 }
            } else {
                athletesByName[skill.name, default: []].formUnion(skill.athleteIDs)
            }
        }

        let itemsToCount = countGroups ? AnySequence(countByName.keys) : AnySequence(athletesByName.keys)
        for name in itemsToCount {
            let count = countGroups ? (countByName[name] ?? 0) : (athletesByName[name]?.count ?? 0)
            if count >= mostRequired {
                sectionDistinctSkills += 1
            }
        }
        maxDistinctSkills = max(maxDistinctSkills, sectionDistinctSkills)
    }
    return maxDistinctSkills
}
