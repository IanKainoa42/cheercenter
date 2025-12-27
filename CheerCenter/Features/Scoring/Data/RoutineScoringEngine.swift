import CoreData
import Foundation
import SwiftUI

// MARK: - Routine Scoring Engine (Refactored)

/// Refactored RoutineScoringEngine that separates pure calculation functions from Core Data operations.
/// This improves performance, testability, and thread-safety by delegating calculations to pure functions.
@MainActor
class RoutineScoringEngine: ObservableObject {
    @Published var currentScore: RoutineScore?
    @Published var scoringGuidance: [ScoringGuidance] = []
    @Published var scoringReadiness: ScoringReadiness?
    @Published var pyramidSkills: [String] = []
    @Published var isInitialized = false

    private var skillClassifier: SkillClassifier?
    private var pendingScoringRequests: [Team] = []
    private let jumpSkillKeywords: [String] = [
        "JUMP", "TOE TOUCH", "PIKE", "HURDLER", "FRONT", "SIDE", "SWITCH", "DOUBLE", "TRIPLE",
    ]

    init() {
        // Load skills asynchronously to avoid blocking app startup
        loadSkillsAsync()
    }

    private func loadSkillsAsync() {
        Task { [weak self] in
            guard let self = self else { return }

            // No longer need to pre-load skills for classification as we use TaggingService
            await MainActor.run {
                self.skillClassifier = SkillClassifier()
                self.isInitialized = true
                self.processPendingScoringRequests()
            }
        }
    }

    private func processPendingScoringRequests() {
        let requests = pendingScoringRequests
        pendingScoringRequests.removeAll()

        for team in requests {
            scoreRoutine(for: team)
        }
    }

    /// Score a complete routine - orchestrator that handles Core Data ↔ value-type conversion and UI publishing
    func scoreRoutine(for team: Team) {
        guard isInitialized, let classifier = skillClassifier else {
            // Queue the scoring request for when initialization completes
            pendingScoringRequests.append(team)
            return
        }

        guard team.routine != nil else {
            currentScore = nil
            scoringReadiness = nil
            scoringGuidance = [
                ScoringGuidance(
                    category: "General", message: "No routine found for this team", priority: .high)
            ]
            return
        }

        Task { [weak self] in
            guard let self = self else { return }

            // Snapshot inputs on the main actor to avoid capturing non-Sendable Core Data objects across concurrency domains
            let teamSize = team.athletes?.count ?? 0
            let routineSkills: [Skill] =
                CoreDataSafetyUtils.safeGetObjects(team.routine?.skills, as: Skill.self).map(
                    Array.init) ?? []

            // Early return if no skills to process
            guard !routineSkills.isEmpty else {
                await MainActor.run {
                    self.currentScore = nil
                    self.scoringReadiness = nil
                    self.scoringGuidance = [
                        ScoringGuidance(
                            category: "General", message: "No skills found in routine",
                            priority: .high)
                    ]
                }
                return
            }

            // Transform Core Data objects into Sendable value representations before leaving the main actor
            let snapshots: [SkillSnapshot] = routineSkills.compactMap { skill in
                self.createSkillSnapshot(from: skill)
            }

            // Create team snapshot
            let teamSnapshot = TeamSnapshot(size: teamSize, skills: snapshots)

            // Compute off the main actor using a detached task with Sendable inputs
            let scoringResult: (RoutineScore, [ScoringGuidance], [String], ScoringReadiness) =
                await Task.detached(
                    priority: .userInitiated
                ) { [teamSnapshot, classifier] in
                    // Use pure calculation functions
                    let score = calculateRoutineScore(
                        teamSnapshot: teamSnapshot, classifier: classifier)
                    let guidance = generateScoringGuidance(
                        standingScore: score.standingTumbling,
                        runningScore: score.runningTumbling,
                        stuntsScore: score.stunts,
                        teamSize: teamSnapshot.size
                    )
                    let pyramidSkills = extractPyramidSkills(
                        teamSnapshot: teamSnapshot, classifier: classifier)
                    let readiness = assessScoringReadiness(
                        teamSnapshot: teamSnapshot, classifier: classifier)

                    return (score, guidance, pyramidSkills, readiness)
                }.value

            // Update UI on the main actor
            self.currentScore = scoringResult.0
            self.scoringGuidance = scoringResult.1
            self.pyramidSkills = scoringResult.2
            self.scoringReadiness = scoringResult.3

            #if DEBUG
                print("✅ SCORING COMPLETE - Published to ticker:")
                print(
                    "  Stunts: \(scoringResult.0.stunts.difficulty) / \(scoringResult.0.stunts.maxDifficulty)"
                )
                print(
                    "  Stunts DoD: \(scoringResult.0.stunts.degreeOfDifficulty) / \(scoringResult.0.stunts.maxDegreeOfDifficulty)"
                )
                print(
                    "  Stunts MP: \(scoringResult.0.stunts.maxParticipationBonus) / \(scoringResult.0.stunts.maxParticipationBonusPossible)"
                )
            #endif
        }
    }

    // MARK: - Helper Methods

    /// Create a SkillSnapshot from a Core Data Skill object with proper error handling
    private func createSkillSnapshot(from skill: Skill) -> SkillSnapshot? {
        // Safely access Core Data properties with nil checks
        guard let name = skill.name, !name.isEmpty else {
            AppLogger.warning(
                "RoutineScoringEngine: Skill with empty name found", category: .business)
            return nil
        }

        let difficulty = skill.difficulty ?? ""
        let sectionName = skill.sectionName ?? ""
        let athleteCount = skill.athletes?.count ?? 0

        // Process stunt groups with error handling
        let (stuntGroupCount, stuntGroupHasMembers) = processStuntGroups(skill.stuntGroups)

        // Determine final participation count based on category
        // Stunts/Tosses/Pyramids -> Group Count
        // Tumbling/Jumps -> Athlete Count
        var finalCount = athleteCount
        let categoryName = skill.category?.name?.uppercased() ?? ""

        if categoryName.contains("STUNT") || categoryName.contains("TOSS")
            || categoryName.contains("PYRAMID")
        {
            if stuntGroupCount > 0 {
                finalCount = stuntGroupCount
            }
        }

        // Extract athlete IDs safely
        var athleteIDs = Set<String>()
        if let athletes = skill.athletes as? Set<NSManagedObject> {
            athletes.forEach { athleteIDs.insert($0.objectID.uriRepresentation().absoluteString) }
        }

        // Generate tags using TaggingService
        let tags = TaggingService.generateTags(
            for: name,
            category: categoryName,
            difficulty: difficulty,
            level: 0  // Level is not strictly required for basic classification
        )

        return SkillSnapshot(
            name: name,
            difficulty: difficulty,
            sectionName: sectionName,
            stuntGroupHasMembers: stuntGroupHasMembers,
            athleteCount: finalCount,
            groupCount: stuntGroupCount,
            athleteIDs: athleteIDs,
            tags: tags
        )
    }

    /// Process stunt groups and extract count and member information
    private func processStuntGroups(_ stuntGroups: NSSet?) -> (count: Int, hasMembers: Bool) {
        // Use safe extraction to handle corrupted NSSet containing NSNumber objects
        guard let stuntGroups = CoreDataSafetyUtils.safeGetObjects(stuntGroups, as: StuntGroup.self)
        else {
            return (0, false)
        }

        // Count stunt group instances (1 group = 1 skill instance)
        let count = stuntGroups.count

        // Check if any stunt groups have members
        let hasMembers = stuntGroups.contains { group in
            group.flyer != nil || group.spotter != nil || group.mainBase != nil
                || group.sideBase != nil || group.frontSpot != nil
        }

        return (count, hasMembers)
    }
}
