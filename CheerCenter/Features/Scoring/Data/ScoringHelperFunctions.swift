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

/// Calculate max participation points for guidance generation
func calculateMaxParticipationPoints(currentDoD: Double) -> Double {
    switch currentDoD {
    case ...ScoringConstants.lowDoDThreshold: return ScoringConstants.lowDoDThreshold
    case ...ScoringConstants.mediumDoDThreshold: return ScoringConstants.mediumDoDThreshold
    case ...ScoringConstants.highDoDThreshold: return ScoringConstants.highDoDThreshold
    default: return ScoringConstants.highDoDThreshold
    }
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
            count = categorySkills.filter { $0.stuntGroupHasMembers }.count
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
            let count: Int
            if countGroups {
                count = sameSkills.filter { $0.stuntGroupHasMembers }.count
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
