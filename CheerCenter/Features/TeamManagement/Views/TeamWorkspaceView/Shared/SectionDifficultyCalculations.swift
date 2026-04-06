import CheerRulesKit
import CoreData
import Foundation

// MARK: - Section Difficulty Calculations

/// Calculate difficulty status for a section of skills
struct SectionDifficultyCalculations {
    /// Calculate difficulty status for stunts
    static func calculateStuntsDifficulty(skills: [Skill], teamSize: Int) -> SectionDifficultyStatus {
        // Group skills by name first to handle duplicate entries
        let groupedByName = Dictionary(grouping: skills) { $0.name ?? "" }

        // Convert to StuntSkill objects, unioning stunt group IDs for same-named skills
        let stuntSkills = groupedByName.compactMap { name, instances -> StuntSkill? in
            guard !name.isEmpty else { return nil }

            // Union stunt group object IDs across all instances of the same skill
            // swiftlint:disable:next nsmanagedobjectid
            var uniqueGroupIDs = Set<NSManagedObjectID>()
            for skill in instances {
                if let groups = skill.stuntGroups as? Set<StuntGroup> {
                    uniqueGroupIDs.formUnion(groups.map { $0.objectID })
                }
            }

            // Use first instance's metadata for difficulty/tier
            let firstInstance = instances[0]
            let difficulty = firstInstance.difficulty ?? ""
            let tier = SkillTier.from(difficulty: difficulty)
            let isLevelAppropriate = difficulty.contains("Level Appropriate")

            return StuntSkill(
                skillId: name,
                skillName: name,
                tier: tier,
                participants: uniqueGroupIDs.count,  // Count unique groups
                isLevelAppropriate: isLevelAppropriate
            )
        }

        // Calculate score
        let score = StuntsCalculations.calculateStuntsScore(skills: stuntSkills, teamSize: teamSize)

        // Determine what's needed to max out
        let skillsNeeded = analyzeStuntsNeeds(
            stuntSkills: stuntSkills, teamSize: teamSize, currentScore: score)

        return SectionDifficultyStatus(
            current: score.total,
            max: score.maxTotal,
            skillsNeeded: skillsNeeded,
            isMaxed: score.isMaximized
        )
    }

    /// Calculate difficulty status for pyramids
    static func calculatePyramidsDifficulty(skills: [Skill], teamSize: Int)
        -> SectionDifficultyStatus {
        let pyramidSkills = skills.map { skill in
            let difficulty = skill.difficulty ?? ""
            let tier = SkillTier.from(difficulty: difficulty)
            let isLevelAppropriate = difficulty.contains("Level Appropriate")

            return PyramidSkill(
                skillId: skill.name ?? "",
                skillName: skill.name ?? "",
                tier: tier,
                participants: 1,
                isLevelAppropriate: isLevelAppropriate
            )
        }

        let score = PyramidCalculations.calculatePyramidScore(skills: pyramidSkills, teamSize: teamSize)

        // For pyramids: need 4 level-appropriate skills and 30 total skills for max
        var levelAppropriateCount = 0
        for skill in pyramidSkills where skill.isLevelAppropriate {
            levelAppropriateCount += 1
        }
        let skillsNeeded = max(0, 4 - levelAppropriateCount)

        // Determine the range based on level-appropriate skill count using PyramidDifficultyRange
        let range = PyramidDifficultyRange.range(forLevelAppropriateCount: levelAppropriateCount)
        let rangeMin = range.minScore
        let rangeMax = range.maxScore

        let message: String
        if score.isMaximized {
            message = "Difficulty maxed"
        } else if skillsNeeded > 0 {
            message = "Need \(skillsNeeded) more level skills"
        } else if skills.count < 30 {
            message = "Need \(30 - skills.count) more skills total"
        } else {
            message = "Nearly maxed"
        }

        return SectionDifficultyStatus(
            current: score.total,
            max: score.maxTotal,
            skillsNeeded: message,
            isMaxed: score.isMaximized,
            rangeMin: rangeMin,
            rangeMax: rangeMax,
            isPyramid: true
        )
    }

    /// Calculate difficulty status for tosses
    static func calculateTossesDifficulty(skills: [Skill], teamSize: Int) -> SectionDifficultyStatus {
        // Group skills by name first to handle duplicate entries
        let groupedByName = Dictionary(grouping: skills) { $0.name ?? "" }

        // Convert to TossSkill objects, unioning stunt group IDs for same-named skills
        let tossSkills = groupedByName.compactMap { name, instances -> TossSkill? in
            guard !name.isEmpty else { return nil }

            // Union stunt group object IDs across all instances of the same skill
            // swiftlint:disable:next nsmanagedobjectid
            var uniqueGroupIDs = Set<NSManagedObjectID>()
            for skill in instances {
                if let groups = skill.stuntGroups as? Set<StuntGroup> {
                    uniqueGroupIDs.formUnion(groups.map { $0.objectID })
                }
            }

            // Use first instance's metadata for difficulty/tier/section
            let firstInstance = instances[0]
            let difficulty = firstInstance.difficulty ?? ""
            let tier = SkillTier.from(difficulty: difficulty)
            let isLevelAppropriate = difficulty.contains("Level Appropriate")
            let sectionName = firstInstance.sectionName ?? ""

            return TossSkill(
                skillId: name,
                skillName: name,
                tier: tier,
                participants: uniqueGroupIDs.count,  // Count unique groups
                isLevelAppropriate: isLevelAppropriate,
                sectionName: sectionName
            )
        }

        let score = TossesAndJumpsCalculations.calculateTossesScore(
            skills: tossSkills, teamSize: teamSize)

        // Analyze what's needed
        let skillsNeeded = analyzeTossesNeeds(
            tossSkills: tossSkills, teamSize: teamSize, currentScore: score)

        return SectionDifficultyStatus(
            current: score.total,
            max: score.maxTotal,
            skillsNeeded: skillsNeeded,
            isMaxed: score.isMaximized
        )
    }

    // MARK: - Private Helpers

    /// Analyze what stunts need to max out difficulty
    private static func analyzeStuntsNeeds(
        stuntSkills: [StuntSkill],
        teamSize: Int,
        currentScore: CategoryScore
    ) -> String {
        guard let thresholds = UnitedBuildingRubric.row(forAthleteCount: teamSize) else {
            return "Team size out of range"
        }

        if currentScore.isMaximized {
            return "Difficulty maxed"
        }

        let majorityGroups = thresholds.majorityGroups
        let maxGroups = thresholds.maxGroups

        // Analyze current state
        let levelSkillsByMajority = stuntSkills.filter { skill in
            skill.participants >= majorityGroups && skill.isLevelAppropriate
        }
        let uniqueLevelSkills = Set(levelSkillsByMajority.lazy.map { $0.skillId }).count

        let advancedSkillsByMajority = stuntSkills.filter { skill in
            skill.participants >= majorityGroups && skill.tier.isAdvancedOrElite
        }
        let uniqueAdvancedSkills = Set(advancedSkillsByMajority.lazy.map { $0.skillId }).count

        let eliteSkillsByMax = stuntSkills.filter { skill in
            skill.participants >= maxGroups && skill.tier == .elite
        }
        let hasEliteMax = !eliteSkillsByMax.isEmpty

        // Check if they have skills by MAX but not Elite tier
        let skillsByMax = stuntSkills.filter { skill in
            skill.participants >= maxGroups
        }
        let hasNonEliteMax = !skillsByMax.isEmpty && !hasEliteMax

        // Determine what's needed based on what's missing
        var missingComponents: [String] = []

        if uniqueLevelSkills < 4 {
            let needed = 4 - uniqueLevelSkills
            missingComponents.append("\(needed) level skill\(needed == 1 ? "" : "s") by MAJORITY+")
        }

        if uniqueAdvancedSkills < 4 {
            let needed = 4 - uniqueAdvancedSkills
            // Check if the missing skills could be Elite by MAX (counts for both DoD and Max Part)
            if !hasEliteMax && needed > 0 {
                missingComponents.append("\(needed) Elite by MAJORITY+ (1 by MAX for max part)")
            } else {
                missingComponents.append("\(needed) Advanced/Elite by MAJORITY+")
            }
        } else if !hasEliteMax {
            // DoD is satisfied but need Elite by MAX for max participation
            if hasNonEliteMax {
                // They have skills by MAX but not Elite - suggest upgrading
                missingComponents.append("Upgrade 1 skill to Elite tier")
            } else {
                missingComponents.append("1 Elite by MAX (\(maxGroups) groups)")
            }
        }

        if missingComponents.isEmpty {
            return "Nearly maxed"
        } else if missingComponents.count == 1 {
            return "Need " + missingComponents[0]
        } else {
            return "Need " + missingComponents.joined(separator: " + ")
        }
    }

    /// Analyze what tosses need to max out difficulty
    private static func analyzeTossesNeeds(
        tossSkills: [TossSkill],
        teamSize: Int,
        currentScore: CategoryScore
    ) -> String {
        if currentScore.isMaximized {
            return "Difficulty maxed"
        }

        guard let thresholds = UnitedBuildingRubric.tossRow(forAthleteCount: teamSize) else {
            return "Team size out of range"
        }

        let levelTosses = tossSkills.filter { $0.isLevelAppropriate }

        if levelTosses.isEmpty {
            return "Need level-appropriate tosses"
        }

        // Check if in same section
        let sections = Set(levelTosses.lazy.map { $0.sectionName })
        if sections.count > 1 {
            return "Need all level tosses in same section"
        }

        // Check MAJORITY groups
        // Optimization: Using .lazy avoids allocating an intermediate array before calculating the max
        let maxParticipants = levelTosses.lazy.map { $0.participants }.max() ?? 0
        if maxParticipants < thresholds.majorityGroups {
            let needed = thresholds.majorityGroups - maxParticipants
            return "Need \(needed) more group\(needed == 1 ? "" : "s") for MAJORITY"
        }

        return "Nearly maxed"
    }
}

// MARK: - Section Difficulty Status

struct SectionDifficultyStatus {
    let current: Double
    let max: Double
    let skillsNeeded: String
    let isMaxed: Bool
    let rangeMin: Double?
    let rangeMax: Double?
    let isPyramid: Bool

    init(
        current: Double,
        max: Double,
        skillsNeeded: String,
        isMaxed: Bool,
        rangeMin: Double? = nil,
        rangeMax: Double? = nil,
        isPyramid: Bool = false
    ) {
        self.current = current
        self.max = max
        self.skillsNeeded = skillsNeeded
        self.isMaxed = isMaxed
        self.rangeMin = rangeMin
        self.rangeMax = rangeMax
        self.isPyramid = isPyramid
    }

    var percentage: Double {
        max > 0 ? (current / max) * 100 : 0
    }

    var formattedScore: String {
        if isPyramid, let rangeMin = rangeMin, let rangeMax = rangeMax {
            return String(format: "%.1f-%.1f", rangeMin, rangeMax)
        } else {
            return String(format: "%.1f/%.1f", current, max)
        }
    }
}
