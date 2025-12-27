import Foundation

// MARK: - Pyramid Calculations

/// Score pyramid difficulty based on total pyramid skills and level-appropriate count
func scorePyramid(teamSize: Int, pyramidSkills: [String], levelAppropriateCount: Int)
    -> CategoryScore
{
    // Determine range and interpolate within range based on total count up to 30
    let reachedHigh = levelAppropriateCount >= 4
    let rangeMin: Double = reachedHigh ? 3.5 : 3.0
    let rangeMax: Double = reachedHigh ? 4.0 : 3.5

    let clampedCount = min(max(pyramidSkills.count, 0), 30)
    let progress = Double(clampedCount) / 30.0
    let difficulty = rangeMin + (rangeMax - rangeMin) * progress

    return CategoryScore(
        difficulty: difficulty,
        degreeOfDifficulty: 0.0,
        maxParticipationBonus: 0.0,
        maxDifficulty: 4.0,
        maxDegreeOfDifficulty: 0.0,
        maxParticipationBonusPossible: 0.0
    )
}

/// Calculate complete pyramid score
public func calculatePyramidScore(skills: [PyramidSkill], teamSize: Int) -> CategoryScore {
    let pyramidSkillNames = skills.map { $0.skillName }
    let levelAppropriateCount = skills.filter { $0.isLevelAppropriate }.count

    #if DEBUG
        print("🔺 PYRAMID DEBUG:")
        print("  Team Size: \(teamSize)")
        print("  Total Pyramid Skills: \(skills.count)")
        print("  Level Appropriate Count: \(levelAppropriateCount)")
        for skill in skills.prefix(5) {
            print(
                "    - \(skill.skillName): \(skill.participants) groups, tier: \(skill.tier), level: \(skill.isLevelAppropriate)"
            )
        }
        let result = scorePyramid(
            teamSize: teamSize, pyramidSkills: pyramidSkillNames,
            levelAppropriateCount: levelAppropriateCount)
        print("  Difficulty Score: \(result.difficulty)")
    #endif

    return scorePyramid(
        teamSize: teamSize, pyramidSkills: pyramidSkillNames,
        levelAppropriateCount: levelAppropriateCount)
}
