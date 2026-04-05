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
        let categorySkills = skills.filter { classifier($0.name) }
        let skillsByName = Dictionary(grouping: categorySkills) { $0.name }
        for (_, sameSkills) in skillsByName {
            let athletesInSameSkill = sameSkills.reduce(into: Set<String>()) { set, skill in
                set.formUnion(skill.athleteIDs)
            }.count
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
        let categorySkills = skills.filter { classifier($0.name) }
        let skillsByName = Dictionary(grouping: categorySkills) { $0.name }
        var sectionDistinctSkills = 0
        for (_, sameSkills) in skillsByName {
            // Determine counting rule based on classifier/category
            // Note: Since we only have the skill name here, we rely on the classifier passed in.
            // Ideally, we would know the category type directly.
            // For now, we infer based on the countGroups flag which aligns with the rules.

            let count: Int
            if countGroups {
                var tempCount = 0
                for skill in sameSkills where skill.stuntGroupHasMembers { tempCount += 1 }
                count = tempCount
            } else {
                count =
                    sameSkills.reduce(into: Set<String>()) { set, skill in
                        set.formUnion(skill.athleteIDs)
                    }.count
            }

            if count >= mostRequired {
                sectionDistinctSkills += 1
            }
        }
        maxDistinctSkills = max(maxDistinctSkills, sectionDistinctSkills)
    }
    return maxDistinctSkills
}
