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

            do {
                let allSkills = try await OfficialSkillsData.shared.getAllSkills()

                // Process skill categorization on background queue to avoid blocking main thread
                let categorizedSkills = await Task.detached(priority: .utility) {
                    let standingTumblingNames = Set(
                        allSkills
                            .filter { $0.category == "Standing Tumbling" }
                            .map { $0.name.uppercased() })

                    let runningTumblingNames = Set(
                        allSkills
                            .filter { $0.category == "Running Tumbling" }
                            .map { $0.name.uppercased() })

                    let stuntCategories = [
                        "Stunts - Release Style", "Stunts - Inversion Style", "Stunts - Twisting",
                        "Stunts - Combination/Other", "Stunts - Dismount",
                    ]
                    let stuntNames = Set(
                        allSkills
                            .filter { stuntCategories.contains($0.category) }
                            .map { $0.name.uppercased() })

                    let tossNames = Set(
                        allSkills
                            .filter { $0.category == "Tosses" }
                            .map { $0.name.uppercased() })

                    return (standingTumblingNames, runningTumblingNames, stuntNames, tossNames)
                }.value

                await MainActor.run {
                    // Create skill classifier directly
                    self.skillClassifier = SkillClassifier(
                        standingTumbling: categorizedSkills.0,
                        runningTumbling: categorizedSkills.1,
                        stunts: categorizedSkills.2,
                        tosses: categorizedSkills.3,
                        jumpKeywords: self.jumpSkillKeywords
                    )
                    self.isInitialized = true

                    // Process any pending scoring requests
                    self.processPendingScoringRequests()
                }
            } catch {
                AppLogger.error(
                    "RoutineScoringEngine: Error loading skills for scoring engine: \(error)",
                    category: .business)
                await MainActor.run {
                    self.isInitialized = true
                    // Process any pending scoring requests with empty classifier
                    self.processPendingScoringRequests()
                }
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
                CheerCenter.ScoringGuidance(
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
                        CheerCenter.ScoringGuidance(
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
                    let score = CheerCenter.calculateRoutineScore(
                        teamSnapshot: teamSnapshot, classifier: classifier)
                    let guidance = CheerCenter.generateScoringGuidance(
                        standingScore: score.standingTumbling,
                        runningScore: score.runningTumbling,
                        stuntsScore: score.stunts,
                        teamSize: teamSnapshot.size
                    )
                    let pyramidSkills = CheerCenter.extractPyramidSkills(
                        teamSnapshot: teamSnapshot, classifier: classifier)
                    let readiness = CheerCenter.assessScoringReadiness(
                        teamSnapshot: teamSnapshot, classifier: classifier)

                    return (score, guidance, pyramidSkills, readiness)
                }.value

            // Update UI on the main actor
            self.currentScore = scoringResult.0
            self.scoringGuidance = scoringResult.1
            self.pyramidSkills = scoringResult.2
            self.scoringReadiness = scoringResult.3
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

        return SkillSnapshot(
            name: name,
            difficulty: difficulty,
            sectionName: sectionName,
            stuntGroupHasMembers: stuntGroupHasMembers,
            athleteCount: finalCount,
            groupCount: stuntGroupCount,
            athleteIDs: athleteIDs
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
