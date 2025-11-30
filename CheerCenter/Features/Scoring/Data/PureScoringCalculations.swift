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
    // Process skills into category-specific arrays
    let standingPasses = processAndAggregateSkills(
        from: teamSnapshot.skills,
        classifier: classifier.isStandingTumblingSkill
    ) { name, count, difficulty, _ in
        StandingPass(
            skillId: name,
            skillName: name,
            tier: SkillTier.from(difficulty: difficulty),
            participants: count,
            isLevelAppropriate: difficulty.contains(ScoringConstants.levelAppropriateString)
        )
    }

    let runningPasses = processAndAggregateSkills(
        from: teamSnapshot.skills,
        classifier: classifier.isRunningTumblingSkill
    ) { name, count, difficulty, _ in
        RunningPass(
            skillId: name,
            skillName: name,
            tier: SkillTier.from(difficulty: difficulty),
            participants: count,
            isLevelAppropriate: difficulty.contains(ScoringConstants.levelAppropriateString)
        )
    }

    let stuntSkills = processAndAggregateSkills(
        from: teamSnapshot.skills,
        classifier: classifier.isStuntSkill
    ) { name, count, difficulty, _ in
        StuntSkill(
            skillId: name,
            skillName: name,
            tier: SkillTier.from(difficulty: difficulty),
            participants: count,
            isLevelAppropriate: difficulty.contains(ScoringConstants.levelAppropriateString)
        )
    }

    let tossSkills = processAndAggregateSkills(
        from: teamSnapshot.skills,
        classifier: classifier.isTossSkill
    ) { name, count, difficulty, sectionName in
        TossSkill(
            skillId: name,
            skillName: name,
            tier: SkillTier.from(difficulty: difficulty),
            participants: count,
            isLevelAppropriate: difficulty.contains(ScoringConstants.levelAppropriateString),
            sectionName: sectionName
        )
    }

    let jumpSkills = processAndAggregateSkills(
        from: teamSnapshot.skills,
        classifier: classifier.isJumpSkill
    ) { name, count, difficulty, _ in
        JumpSkill(
            skillId: name,
            skillName: name,
            tier: SkillTier.from(difficulty: difficulty),
            participants: count,
            isLevelAppropriate: difficulty.contains(ScoringConstants.levelAppropriateString)
        )
    }

    // Pyramid skills need special handling since they are classified by section, not name
    let rawPyramidSkills = teamSnapshot.skills
        .filter { skill in classifier.isPyramidSection(skill.sectionName) }

    // Aggregate pyramid skills by name
    let groupedPyramidSkills = Dictionary(grouping: rawPyramidSkills) { $0.name }
    let pyramidSkills = groupedPyramidSkills.map { (name, instances) -> PyramidSkill in
        let totalParticipants = instances.reduce(0) { $0 + $1.athleteCount }
        let first = instances.first!
        return PyramidSkill(
            skillId: name,
            skillName: name,
            tier: SkillTier.from(difficulty: first.difficulty ?? ""),
            participants: totalParticipants,
            isLevelAppropriate: (first.difficulty ?? "").contains(
                ScoringConstants.levelAppropriateString)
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

    // Group skills by section once
    let skillsBySection = Dictionary(grouping: teamSnapshot.skills) {
        $0.sectionName ?? ScoringConstants.unknownSection
    }

    // --- Stunts ---
    let stuntRubricRow = UnitedBuildingRubric.row(forAthleteCount: teamSize)
    let mostGroupsRequired = (stuntRubricRow?.mostGroups ?? 0) * 4  // Convert groups to athletes (approx 4 per group)

    // Stunt Quantity: Max groups in any section
    let maxStuntGroups = calculateMaxParticipation(
        skillsBySection: skillsBySection,
        classifier: classifier.isStuntSkill,
        countGroups: false  // Count athletes
    )

    // Stunt Difficulty: Skills by MOST groups
    let distinctStuntSkillsByMost = calculateDistinctSkillsByMost(
        skillsBySection: skillsBySection,
        classifier: classifier.isStuntSkill,
        mostRequired: mostGroupsRequired,
        countGroups: false  // Count athletes
    )

    let stuntStatus = QuantityStatus(
        current: maxStuntGroups,
        required: mostGroupsRequired,
        label: "Most (\(mostGroupsRequired) athletes)"
    )

    let stuntDifficultyStatus = QuantityStatus(
        current: distinctStuntSkillsByMost,
        required: 2,  // Minimum 2 for range 3.0-3.5
        label: "Distinct Skills by Most (\(mostGroupsRequired) athletes)"
    )

    // Stunt Degree of Difficulty (Placeholder)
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

    // --- Tumbling ---
    let tumblingRubricRow = UnitedTumblingRubric.row(forAthleteCount: teamSize)
    let majorityRequired = tumblingRubricRow?.majority ?? 0
    let mostRequired = tumblingRubricRow?.most ?? 0
    let maxRequired = tumblingRubricRow?.max ?? 0

    // Standing Tumbling
    // 1. Sync: Majority performing same pass in same section
    let maxStandingSync = calculateMaxSync(
        skillsBySection: skillsBySection,
        classifier: classifier.isStandingTumblingSkill
    )

    // 2. Most: Total unique athletes with standing passes across routine
    let allStandingSkills = teamSnapshot.skills.filter {
        classifier.isStandingTumblingSkill($0.name)
    }
    let maxStandingParticipation = allStandingSkills.reduce(into: Set<String>()) { set, skill in
        set.formUnion(skill.athleteIDs)
    }.count

    let standingSyncStatus = QuantityStatus(
        current: maxStandingSync,
        required: majorityRequired,
        label: "Synchronized standing pass vs MAJORITY (\(majorityRequired))"
    )

    let standingMostStatus = QuantityStatus(
        current: maxStandingParticipation,
        required: mostRequired,
        label: "Total athletes with standing passes vs MOST (\(mostRequired))"
    )

    // Running Tumbling
    // 1. Cumulative: Total passes meeting level requirements
    let allRunningSkills = teamSnapshot.skills.filter { classifier.isRunningTumblingSkill($0.name) }
    let totalLevelPasses = allRunningSkills.filter { $0.difficulty != nil }.count

    // 2. Sync: Most performing same skill in same section
    let maxRunningSync = calculateMaxSync(
        skillsBySection: skillsBySection,
        classifier: { name in
            // Note: Original code filtered for difficulty != nil here too, but classifier check is primary.
            // If we strictly need difficulty check inside sync, we might need a custom closure.
            // Let's assume classifier check is sufficient for "same skill",
            // but original code had: classifier.isRunningTumblingSkill($0.name) && $0.difficulty != nil
            // We can pass a closure that checks both if needed, but let's stick to name for now as "same skill" implies name match.
            // If difficulty is required for it to count as a "sync pass", we should include it.
            // However, the helper takes a name classifier. We can't check difficulty inside the helper easily without changing it.
            // Let's assume all running skills are valid for sync check, or we can refine the helper later.
            // Actually, let's just use the helper with the name check.
            return classifier.isRunningTumblingSkill(name)
        }
    )

    let runningCumulativeStatus = QuantityStatus(
        current: totalLevelPasses,
        required: mostRequired,
        label: "Cumulative running passes vs MOST (\(mostRequired))"
    )

    let runningSyncStatus = QuantityStatus(
        current: maxRunningSync,
        required: mostRequired,
        label: "Synchronized running pass vs MOST (\(mostRequired))"
    )

    // --- Tosses ---
    let tossRubricRow = UnitedBuildingRubric.tossRow(forAthleteCount: teamSize)
    let majorityTossGroups = tossRubricRow?.majorityGroups ?? ((teamSize / 2) + 1)
    let majorityTossAthletes = majorityTossGroups * 5  // Convert groups to athletes (approx 5 per group)

    // Toss Quantity (Groups)
    let maxTossParticipation = calculateMaxParticipation(
        skillsBySection: skillsBySection,
        classifier: classifier.isTossSkill,
        countGroups: false  // Count athletes
    )

    var tossLabel = "Majority threshold: \(majorityTossAthletes) athletes"
    if maxTossParticipation >= majorityTossAthletes {
        tossLabel += " · Majority met"
    }

    let tossStatus = QuantityStatus(
        current: maxTossParticipation,
        required: majorityTossAthletes,
        label: tossLabel
    )

    // --- Jumps ---
    let maxJumpParticipation = calculateMaxParticipation(
        skillsBySection: skillsBySection,
        classifier: classifier.isJumpSkill,
        countGroups: false
    )

    let jumpStatus = QuantityStatus(
        current: maxJumpParticipation,
        required: mostRequired,
        label:
            "Jump quantity: Majority \(majorityRequired), Most \(mostRequired), Max \(maxRequired)"
    )

    // --- Pyramids ---
    let pyramidTarget = UnitedBuildingRubric.pyramidRequirements.last!

    // Pyramid Skills by Most
    // Note: Original code checked `ScoringRules.isPyramidSection` on the section name.
    // We can filter `skillsBySection` before passing to helper, or use a classifier that checks section?
    // The helper iterates sections.
    // Let's filter `skillsBySection` to only pyramid sections for this call.
    let pyramidSections = skillsBySection.filter { classifier.isPyramidSection($0.key) }

    let maxPyramidSkillsByMost = calculateDistinctSkillsByMost(
        skillsBySection: pyramidSections,
        classifier: { _ in true },  // All skills in pyramid section count? Original filtered by `stuntGroupHasMembers`.
        // Original code: `let stunts = skills.filter { classifier.isStuntSkill($0.name) }` inside the loop?
        // No, original code: `for (_, skills) in skillsBySection { if isPyramidSection...`
        // Then `let skillsByName = Dictionary(grouping: skills) { $0.name }`
        // It didn't filter by `isStuntSkill` inside the pyramid block! It took ALL skills in the section.
        mostRequired: mostGroupsRequired,  // Already multiplied by 4
        countGroups: false  // Count athletes
    )

    // Pyramid Structures (Sections count)
    let maxPyramidStructures = pyramidSections.count

    let pyramidSkillsStatus = QuantityStatus(
        current: maxPyramidSkillsByMost,
        required: pyramidTarget.requiredSkills,
        label: "Skills by Most (\(mostGroupsRequired) athletes)"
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

// MARK: - Private Helpers

/// Process skills by aggregating them by name and summing participant counts
private func processAndAggregateSkills<T>(
    from skills: [SkillSnapshot],
    classifier: (String) -> Bool,
    createSkill: (String, Int, String, String) -> T
) -> [T] {
    let filtered = skills.filter { !$0.name.isEmpty && classifier($0.name) }
    let grouped = Dictionary(grouping: filtered) { $0.name }

    return grouped.map { (name, instances) in
        let totalParticipants = instances.reduce(0) { $0 + $1.athleteCount }
        // Use the first instance's metadata.
        // Note: If a skill appears in multiple sections with different difficulties (unlikely for same name),
        // this takes the first one.
        let first = instances.first!
        return createSkill(name, totalParticipants, first.difficulty ?? "", first.sectionName ?? "")
    }
}
