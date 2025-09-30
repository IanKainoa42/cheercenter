import Foundation
import CoreData
import SwiftUI

// MARK: - Routine Scoring Engine (Refactored)

/// Refactored RoutineScoringEngine that separates pure calculation functions from Core Data operations.
/// This improves performance, testability, and thread-safety by delegating calculations to pure functions.
@MainActor
class RoutineScoringEngine: ObservableObject {
    @Published var currentScore: RoutineScore?
    @Published var scoringGuidance: [ScoringGuidance] = []
    @Published var pyramidSkills: [String] = []
    @Published var isInitialized = false
    
    private let context: NSManagedObjectContext
    private var skillClassifier: SkillClassifier?
    
    // Cached skill sets for performance
    private var standingTumblingSkillNames: Set<String> = []
    private var runningTumblingSkillNames: Set<String> = []
    private var stuntSkillNames: Set<String> = []
    private var tossSkillNames: Set<String> = []
    private var jumpSkillKeywords: [String] = ["JUMP", "TOE TOUCH", "PIKE", "HURDLER", "FRONT", "SIDE", "SWITCH", "DOUBLE", "TRIPLE"]
    
    init(context: NSManagedObjectContext = PersistenceController.shared.container.viewContext) {
        self.context = context
        
        // Load skills asynchronously to avoid blocking app startup
        loadSkillsAsync()
    }
    
    private func loadSkillsAsync() {
        OfficialSkillsData.shared.getAllSkills { [weak self] (allSkills: [OfficialSkill]) in
            guard let self = self else { return }
            
            // Process skill categorization on background queue to avoid blocking main thread
            DispatchQueue.global(qos: .utility).async {
                let standingTumblingNames = Set(allSkills
                    .filter { $0.category == "Standing Tumbling" }
                    .map { $0.name.uppercased() })
                
                let runningTumblingNames = Set(allSkills
                    .filter { $0.category == "Running Tumbling" }
                    .map { $0.name.uppercased() })
                
                let stuntCategories = [
                    "Stunts - Release Style", "Stunts - Inversion Style", "Stunts - Twisting",
                    "Stunts - Combination/Other", "Stunts - Dismount"
                ]
                let stuntNames = Set(allSkills
                    .filter { stuntCategories.contains($0.category) }
                    .map { $0.name.uppercased() })
                
                let tossNames = Set(allSkills
                    .filter { $0.category == "Tosses" }
                    .map { $0.name.uppercased() })
                
                DispatchQueue.main.async {
                    self.standingTumblingSkillNames = standingTumblingNames
                    self.runningTumblingSkillNames = runningTumblingNames
                    self.stuntSkillNames = stuntNames
                    self.tossSkillNames = tossNames
                    self.isInitialized = true
                    
                    // Create skill classifier
                    self.skillClassifier = SkillClassifier(
                        standingTumbling: standingTumblingNames,
                        runningTumbling: runningTumblingNames,
                        stunts: stuntNames,
                        tosses: tossNames,
                        jumpKeywords: self.jumpSkillKeywords
                    )
                }
            }
        }
    }
    
    /// Score a complete routine - orchestrator that handles Core Data ↔ value-type conversion and UI publishing
    func scoreRoutine(for team: Team) {
        guard isInitialized, let classifier = skillClassifier else {
            // If not initialized yet, wait for initialization and then score
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in
                self?.scoreRoutine(for: team)
            }
            return
        }
        
        guard team.routine != nil else {
            currentScore = nil
            scoringGuidance = [ScoringGuidance(category: "General", message: "No routine found for this team", priority: .high)]
            return
        }
        
        Task { [weak self] in
            guard let self else { return }
            
            // Snapshot inputs on the main actor to avoid capturing non-Sendable Core Data objects across concurrency domains
            let teamSize = team.athletes?.count ?? 0
            let routineSkills: [Skill] = (team.routine?.skills as? Set<Skill>).map(Array.init) ?? []
            
            // Early return if no skills to process
            guard !routineSkills.isEmpty else {
                await MainActor.run {
                    self.currentScore = nil
                    self.scoringGuidance = [ScoringGuidance(category: "General", message: "No skills found in routine", priority: .high)]
                }
                return
            }

            // Transform Core Data objects into Sendable value representations before leaving the main actor
            let snapshots: [SkillSnapshot] = routineSkills.compactMap { skill in
                // Safely access Core Data properties with nil checks
                guard let name = skill.name, !name.isEmpty else { return nil }
                let difficulty = skill.difficulty ?? ""
                let sectionName = skill.sectionName ?? ""
                var stuntGroupInstanceCount = 0
                var stuntGroupHasMembers = false
                
                if let stuntGroups = skill.stuntGroups as? Set<StuntGroup> {
                    // Count stunt group instances (1 group = 1 skill instance)
                    stuntGroupInstanceCount = stuntGroups.count
                    // Check if any stunt groups have members
                    stuntGroupHasMembers = stuntGroups.contains { group in
                        group.flyer != nil || group.spotter != nil || group.mainBase != nil || group.sideBase != nil || group.frontSpot != nil
                    }
                }
                let athleteCount = skill.athletes?.count ?? 0
                return SkillSnapshot(
                    name: name,
                    difficulty: difficulty,
                    sectionName: sectionName,
                    stuntGroupHasMembers: stuntGroupHasMembers,
                    stuntGroupCount: stuntGroupInstanceCount,
                    athleteCount: athleteCount
                )
            }

            // Create team snapshot
            let teamSnapshot = TeamSnapshot(size: teamSize, skills: snapshots)

            // Compute off the main actor using a detached task with Sendable inputs
            let (routineScore, guidance, pyramidSkillNames): (RoutineScore, [ScoringGuidance], [String]) = await Task.detached(priority: .userInitiated) { [teamSnapshot, classifier] in
                // Use pure calculation functions
                let score = calculateRoutineScore(teamSnapshot: teamSnapshot, classifier: classifier)
                let guidance = generateScoringGuidance(
                    standingScore: score.standingTumbling,
                    runningScore: score.runningTumbling,
                    stuntsScore: score.stunts,
                    teamSize: teamSnapshot.size
                )
                let pyramidSkills = extractPyramidSkills(teamSnapshot: teamSnapshot, classifier: classifier)
                
                return (score, guidance, pyramidSkills)
            }.value

            // Update UI on the main actor
            self.currentScore = routineScore
            self.scoringGuidance = guidance
            self.pyramidSkills = pyramidSkillNames
        }
    }
}

// MARK: - Coaching Guidance

struct ScoringGuidance: Identifiable {
    let id = UUID()
    let category: String
    let message: String
    let priority: Priority
    
    enum Priority: String, CaseIterable {
        case high = "High"
        case medium = "Medium"
        case low = "Low"
        
        var color: String {
            switch self {
            case .high: return "red"
            case .medium: return "orange"
            case .low: return "green"
            }
        }
    }
}