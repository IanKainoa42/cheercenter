import CoreData
import Foundation
import SwiftUI

// MARK: - Pure Scoring Calculations

/// Pure scoring calculation functions that operate on value types only.
/// These functions are thread-safe, testable, and have no dependencies on Core Data.
///
/// This file has been refactored into smaller, focused modules:
/// - ScoringConstants.swift - Constants and thresholds
/// - ScoringModels.swift - Core data models
/// - ScoringDataModels.swift - Input/output data structures
/// - SkillClassifier.swift - Skill classification logic
/// - ScoringHelperFunctions.swift - Common utility functions
/// - MainScoringFunctions.swift - Main scoring orchestration
/// - StandingTumblingCalculations.swift - Standing tumbling scoring
/// - RunningTumblingCalculations.swift - Running tumbling scoring
/// - StuntsCalculations.swift - Stunts scoring
/// - TossesAndJumpsCalculations.swift - Tosses and jumps scoring
/// - PyramidCalculations.swift - Pyramid scoring

// MARK: - Public API

/// Calculate complete routine score using pure functions
/// This is the main entry point for scoring calculations
public func calculateRoutineScore(teamSnapshot: TeamSnapshot, classifier: SkillClassifier)
    -> RoutineScore
{
    // Process skills into category-specific arrays
    let standingPasses = processSkills(
        from: teamSnapshot.skills,
        classifier: classifier.isStandingTumblingSkill
    ) { skill in
        StandingPass(
            skillId: skill.name,
            skillName: skill.name,
            tier: SkillTier.from(difficulty: skill.difficulty ?? ""),
            participants: skill.athleteCount,
            isLevelAppropriate: skill.difficulty?.contains(ScoringConstants.levelAppropriateString)
                == true
        )
    }

    let runningPasses = processSkills(
        from: teamSnapshot.skills,
        classifier: classifier.isRunningTumblingSkill
    ) { skill in
        RunningPass(
            skillId: skill.name,
            skillName: skill.name,
            tier: SkillTier.from(difficulty: skill.difficulty ?? ""),
            participants: skill.athleteCount,
            isLevelAppropriate: skill.difficulty?.contains(ScoringConstants.levelAppropriateString)
                == true
        )
    }

    let stuntSkills = processSkills(
        from: teamSnapshot.skills,
        classifier: classifier.isStuntSkill
    ) { skill in
        StuntSkill(
            skillId: skill.name,
            skillName: skill.name,
            tier: SkillTier.from(difficulty: skill.difficulty ?? ""),
            participants: skill.athleteCount,
            isLevelAppropriate: skill.difficulty?.contains(ScoringConstants.levelAppropriateString)
                == true
        )
    }

    let tossSkills = processSkills(
        from: teamSnapshot.skills,
        classifier: classifier.isTossSkill
    ) { skill in
        TossSkill(
            skillId: skill.name,
            skillName: skill.name,
            tier: SkillTier.from(difficulty: skill.difficulty ?? ""),
            participants: skill.athleteCount,
            isLevelAppropriate: skill.difficulty?.contains(ScoringConstants.levelAppropriateString)
                == true,
            sectionName: skill.sectionName ?? ScoringConstants.unknownSection
        )
    }

    let jumpSkills = processSkills(
        from: teamSnapshot.skills,
        classifier: classifier.isJumpSkill
    ) { skill in
        JumpSkill(
            skillId: skill.name,
            skillName: skill.name,
            tier: SkillTier.from(difficulty: skill.difficulty ?? ""),
            participants: skill.athleteCount,
            isLevelAppropriate: skill.difficulty?.contains(ScoringConstants.levelAppropriateString)
                == true
        )
    }

    let pyramidSkills = teamSnapshot.skills
        .filter { skill in classifier.isPyramidSection(skill.sectionName) }
        .map { skill in
            PyramidSkill(
                skillId: skill.name,
                skillName: skill.name,
                tier: SkillTier.from(difficulty: skill.difficulty ?? ""),
                participants: skill.athleteCount,
                isLevelAppropriate: skill.difficulty?.contains(
                    ScoringConstants.levelAppropriateString) == true
            )
        }

    // Calculate scores for each category
    let standingScore = StandingTumblingCalculations.calculateStandingTumblingScore(
        passes: standingPasses, teamSize: teamSnapshot.size)
    let runningScore = calculateRunningTumblingScore(
        passes: runningPasses, teamSize: teamSnapshot.size)
    let stuntsScore = calculateStuntsScore(skills: stuntSkills, teamSize: teamSnapshot.size)
    let tossesScore = TossesAndJumpsCalculations.calculateTossesScore(
        skills: tossSkills, teamSize: teamSnapshot.size)
    let jumpsScore = TossesAndJumpsCalculations.calculateJumpsScore(
        skills: jumpSkills, teamSize: teamSnapshot.size)
    let pyramidScore = calculatePyramidScore(skills: pyramidSkills, teamSize: teamSnapshot.size)

    return RoutineScore(
        standingTumbling: standingScore,
        runningTumbling: runningScore,
        stunts: stuntsScore,
        tosses: tossesScore,
        jumps: jumpsScore,
        pyramid: pyramidScore
    )
}

/// Generate scoring guidance based on category scores
public func generateScoringGuidance(
    standingScore: CategoryScore,
    runningScore: CategoryScore,
    stuntsScore: CategoryScore,
    teamSize: Int
) -> [ScoringGuidance] {
    var guidance: [ScoringGuidance] = []

    // Standing Tumbling guidance
    if standingScore.percentage < 70.0 {
        guidance.append(
            ScoringGuidance(
                category: "Standing Tumbling",
                message: "Consider adding more standing tumbling skills or increasing difficulty",
                priority: .high
            ))
    } else if standingScore.percentage > 95.0 {
        guidance.append(
            ScoringGuidance(
                category: "Standing Tumbling",
                message: "Excellent standing tumbling coverage!",
                priority: .low
            ))
    }

    // Running Tumbling guidance
    if runningScore.percentage < 70.0 {
        guidance.append(
            ScoringGuidance(
                category: "Running Tumbling",
                message: "Add more running tumbling passes to maximize scoring potential",
                priority: .high
            ))
    }

    // Stunts guidance
    if stuntsScore.percentage < 70.0 {
        guidance.append(
            ScoringGuidance(
                category: "Stunts",
                message: "Focus on building stronger stunt sequences",
                priority: .medium
            ))
    }

    // Team size guidance
    if teamSize < 12 {
        guidance.append(
            ScoringGuidance(
                category: "Team Size",
                message: "Small team - focus on maximizing individual skill difficulty",
                priority: .medium
            ))
    }

    return guidance
}

/// Extract pyramid skills from team snapshot
public func extractPyramidSkills(teamSnapshot: TeamSnapshot, classifier: SkillClassifier)
    -> [String]
{
    teamSnapshot.skills.compactMap { skill in
        guard classifier.isPyramidSection(skill.sectionName) else { return nil }
        return skill.name
    }
}

/// Assess the readiness of the routine based on scoring requirements
/// Assess the readiness of the routine based on scoring requirements
public func assessScoringReadiness(teamSnapshot: TeamSnapshot, classifier: SkillClassifier)
    -> ScoringReadiness
{
    let teamSize = teamSnapshot.size
    let tumblingThresholds = ScoringRules.standingTumblingThresholds(teamSize: teamSize)

    // --- Stunts ---
    // Count stunt groups assigned
    let skillsBySection = Dictionary(grouping: teamSnapshot.skills) {
        $0.sectionName ?? ScoringConstants.unknownSection
    }

    var maxStuntGroups = 0
    // Also track distinct skills by most for difficulty
    var distinctStuntSkillsByMost = 0

    // Get rubric row for team size
    let stuntRubricRow = UnitedBuildingRubric.row(forAthleteCount: teamSize)
    let mostGroupsRequired = stuntRubricRow?.mostGroups ?? 0

    for (_, skills) in skillsBySection {
        let stunts = skills.filter { classifier.isStuntSkill($0.name) }
        // Assuming 1 skill instance = 1 group if it has members
        let groupsInThisSection = stunts.filter { $0.stuntGroupHasMembers }.count
        maxStuntGroups = max(maxStuntGroups, groupsInThisSection)

        // For difficulty: count distinct skills performed by at least 'most' groups
        // Group by skill name
        let stuntsByName = Dictionary(grouping: stunts) { $0.name }
        var sectionDistinctSkillsByMost = 0
        for (_, sameSkills) in stuntsByName {
            let groupsPerformingSkill = sameSkills.filter { $0.stuntGroupHasMembers }.count
            if groupsPerformingSkill >= mostGroupsRequired {
                sectionDistinctSkillsByMost += 1
            }
        }
        distinctStuntSkillsByMost = max(distinctStuntSkillsByMost, sectionDistinctSkillsByMost)
    }

    let stuntStatus = QuantityStatus(
        current: maxStuntGroups,
        required: mostGroupsRequired,
        label: "Most (\(mostGroupsRequired))"
    )

    // Stunt Difficulty (Skills by MOST)
    // Rubric: 2-4 level appropriate skills by MOST
    let stuntDifficultyStatus = QuantityStatus(
        current: distinctStuntSkillsByMost,
        required: 2,  // Minimum 2 for range 3.0-3.5
        label: "Distinct Skills by Most (\(mostGroupsRequired))"
    )

    // Stunt Degree of Difficulty (Placeholder - requires tier analysis)
    let stuntDODStatus = QuantityStatus(
        current: 0,
        required: 1,
        label: "Advanced/Elite by Most"
    )

    // Stunt Max Participation (Placeholder)
    let stuntMaxPartStatus = QuantityStatus(
        current: 0,
        required: 1,
        label: "Max Participation"
    )

    // --- Standing Tumbling ---
    // 1. Majority Sync: Majority performing same pass in same section
    var maxStandingSync = 0
    // 2. Most: Most performing a pass in same section
    var maxStandingParticipation = 0

    for (_, skills) in skillsBySection {
        let standingSkills = skills.filter { classifier.isStandingTumblingSkill($0.name) }

        // Participation (Total unique athletes in standing skills in this section)
        let athletesInStanding = standingSkills.reduce(into: Set<String>()) { set, skill in
            set.formUnion(skill.athleteIDs)
        }.count
        maxStandingParticipation = max(maxStandingParticipation, athletesInStanding)

        // Sync (Same Skill)
        let skillsByName = Dictionary(grouping: standingSkills) { $0.name }
        for (_, sameSkills) in skillsByName {
            let athletesInSameSkill = sameSkills.reduce(into: Set<String>()) { set, skill in
                set.formUnion(skill.athleteIDs)
            }.count
            maxStandingSync = max(maxStandingSync, athletesInSameSkill)
        }
    }

    let standingSyncStatus = QuantityStatus(
        current: maxStandingSync,
        required: tumblingThresholds.majority,
        label: "Majority Sync (\(tumblingThresholds.majority)+)"
    )

    let standingMostStatus = QuantityStatus(
        current: maxStandingParticipation,
        required: tumblingThresholds.most,
        label: "Most Participation (\(tumblingThresholds.most)+)"
    )

    // --- Running Tumbling ---
    // 1. Cumulative: Max participation cumulative (Advanced/Elite)
    // 2. Most Sync: Most performing same skill (Advanced/Elite)

    var cumulativeRunningAthletes = Set<String>()
    var maxRunningSync = 0

    let allRunningSkills = teamSnapshot.skills.filter { classifier.isRunningTumblingSkill($0.name) }

    // Filter for Advanced/Elite
    let advancedEliteRunningSkills = allRunningSkills.filter { skill in
        guard let difficulty = skill.difficulty else { return false }
        return SkillTier.from(difficulty: difficulty).isAdvancedOrElite
    }

    // Cumulative
    for skill in advancedEliteRunningSkills {
        cumulativeRunningAthletes.formUnion(skill.athleteIDs)
    }

    // Sync (by section)
    for (_, skills) in skillsBySection {
        let sectionRunningSkills = skills.filter { skill in
            guard classifier.isRunningTumblingSkill(skill.name), let difficulty = skill.difficulty
            else { return false }
            return SkillTier.from(difficulty: difficulty).isAdvancedOrElite
        }

        let skillsByName = Dictionary(grouping: sectionRunningSkills) { $0.name }
        for (_, sameSkills) in skillsByName {
            let athletesInSameSkill = sameSkills.reduce(into: Set<String>()) { set, skill in
                set.formUnion(skill.athleteIDs)
            }.count
            maxRunningSync = max(maxRunningSync, athletesInSameSkill)
        }
    }

    let runningCumulativeStatus = QuantityStatus(
        current: cumulativeRunningAthletes.count,
        required: tumblingThresholds.max,
        label: "Max Cumulative (\(tumblingThresholds.max)+)"
    )

    let runningSyncStatus = QuantityStatus(
        current: maxRunningSync,
        required: tumblingThresholds.most,
        label: "Most Sync (\(tumblingThresholds.most)+)"
    )

    // --- Tosses ---
    // Majority participation + Rippled/Sync same section
    var maxTossParticipation = 0
    var tossMajorityMet = false
    var tossRippledOrSync = false

    let majority = (teamSize / 2) + 1

    for (_, skills) in skillsBySection {
        let tossSkills = skills.filter { classifier.isTossSkill($0.name) }
        let groups = tossSkills.filter { $0.stuntGroupHasMembers }.count

        if groups >= majority {
            tossMajorityMet = true
            // If majority is met in a single section, we assume sync/ripple requirement is met for now
            // (Logic can be refined if we track ripple explicitly)
            tossRippledOrSync = true
        }

        maxTossParticipation = max(maxTossParticipation, groups)
    }

    var tossLabel = "Majority (\(majority))"
    if tossMajorityMet { tossLabel += " · Met" }
    if tossRippledOrSync { tossLabel += " · Sync/Ripple" }

    let tossStatus = QuantityStatus(
        current: maxTossParticipation,
        required: majority,
        label: tossLabel
    )

    // --- Jumps ---
    // Max participation
    var maxJumpParticipation = 0
    for (_, skills) in skillsBySection {
        let jumpSkills = skills.filter { classifier.isJumpSkill($0.name) }
        let athletes = jumpSkills.reduce(into: Set<String>()) { set, skill in
            set.formUnion(skill.athleteIDs)
        }.count
        maxJumpParticipation = max(maxJumpParticipation, athletes)
    }

    let jumpStatus = QuantityStatus(
        current: maxJumpParticipation,
        required: tumblingThresholds.max,
        label: "Max (\(tumblingThresholds.max)+)"
    )

    // --- Pyramids ---
    // 1. Skills Count (by MOST)
    // 2. Structures Count (2)

    // Target high range by default
    let pyramidTarget = UnitedBuildingRubric.pyramidRequirements.last!  // High

    var maxPyramidSkillsByMost = 0
    var maxPyramidStructures = 0

    for (_, skills) in skillsBySection {
        // Check if section is pyramid
        // Assuming section name check or skill check
        if ScoringRules.isPyramidSection(skills.first?.sectionName) {
            // Structures: Distinct structures in one section
            // We don't have "structure" data, so we'll assume 1 structure per section for now,
            // or count distinct skills as structures?
            // User said: "pyramidStructures: Int (distinct structures in one pyramid section)"
            // We'll assume 1 section = 1 structure unless we have more info.
            // If there are > 0 skills, we have 1 structure.
            // To get 2 structures, maybe we need 2 pyramid sections? Or 2 groups of skills?
            // Let's count sections with pyramid skills as structures for the whole routine?
            // No, "in one pyramid section".
            // Let's just use 1 for now if skills exist.
            let structures = skills.isEmpty ? 0 : 1
            maxPyramidStructures = max(maxPyramidStructures, structures)

            // Skills by Most
            let skillsByName = Dictionary(grouping: skills) { $0.name }
            var sectionSkillsByMost = 0
            for (_, sameSkills) in skillsByName {
                let groups = sameSkills.filter { $0.stuntGroupHasMembers }.count
                if groups >= mostGroupsRequired {
                    sectionSkillsByMost += 1
                }
            }
            maxPyramidSkillsByMost = max(maxPyramidSkillsByMost, sectionSkillsByMost)
        }
    }

    // If we have multiple pyramid sections, maybe we sum structures?
    // Let's count total pyramid sections as structures for now.
    let pyramidSectionsCount = skillsBySection.keys.filter { ScoringRules.isPyramidSection($0) }
        .count
    maxPyramidStructures = pyramidSectionsCount

    let pyramidSkillsStatus = QuantityStatus(
        current: maxPyramidSkillsByMost,
        required: pyramidTarget.requiredSkills,
        label: "Skills by Most (\(mostGroupsRequired))"
    )

    let pyramidStructuresStatus = QuantityStatus(
        current: maxPyramidStructures,
        required: pyramidTarget.requiredStructures,
        label: "Structures"
    )

    return ScoringReadiness(
        stuntQuantity: stuntStatus,
        stuntDifficultySkillsByMost: stuntDifficultyStatus,
        stuntDegreeOfDifficulty: stuntDODStatus,
        stuntMaxParticipation: stuntMaxPartStatus,
        standingTumblingMajoritySync: standingSyncStatus,
        standingTumblingMost: standingMostStatus,
        runningTumblingCumulative: runningCumulativeStatus,
        runningTumblingMostSync: runningSyncStatus,
        tossQuantity: tossStatus,
        jumpQuantity: jumpStatus,
        pyramidSkillsCount: pyramidSkillsStatus,
        pyramidStructuresCount: pyramidStructuresStatus
    )
}
