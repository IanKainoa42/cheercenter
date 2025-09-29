import Foundation
import CoreData
import SwiftUI

// MARK: - Routine Scoring Engine

@MainActor
class RoutineScoringEngine: ObservableObject {
    @Published var currentScore: RoutineScore?
    @Published var scoringGuidance: [ScoringGuidance] = []
    @Published var pyramidSkills: [String] = []
    @Published var isInitialized = false
    
    private let context: NSManagedObjectContext
    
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
                }
            }
        }
    }
    
    /// Score a complete routine - orchestrator that handles Core Data ↔ value-type conversion and UI publishing
    func scoreRoutine(for team: Team) {
        guard isInitialized else {
            // If not initialized yet, wait for initialization and then score
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                self.scoreRoutine(for: team)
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

            // Transform Core Data objects into Sendable value representations before leaving the main actor
            struct SkillSnapshot: Sendable {
                let name: String
                let difficulty: String?
                let sectionName: String?
                let stuntGroupHasMembers: Bool
                let stuntGroupCount: Int
                let athleteCount: Int
            }

            let snapshots: [SkillSnapshot] = routineSkills.map { skill in
                let name = skill.name ?? ""
                let difficulty = skill.difficulty
                let sectionName = skill.sectionName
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

            // Compute off the main actor using a detached task with Sendable inputs
            let (standingTumblingScore, runningTumblingScore, stuntsScore, tossesScore, jumpsScore, pyramidScore, guidance, pyramidSkillNames): (CategoryScore, CategoryScore, CategoryScore, CategoryScore, CategoryScore, CategoryScore, [ScoringGuidance], [String]) = await Task.detached(priority: .userInitiated) { [snapshots, teamSize] in
                // Rebuild the value-model inputs needed by the pure scoring functions from snapshots

                // Standing passes
                var standingPasses: [StandingPass] = []
                var standingLevelCount = 0
                for s in snapshots {
                    guard !s.name.isEmpty else { continue }
                    if await self.isStandingTumblingSkill(s.name) {
                        let tier = SkillTier.from(difficulty: s.difficulty ?? "")
                        let participants = s.athleteCount
                        if tier == .level { standingLevelCount = max(standingLevelCount, participants) }
                        standingPasses.append(StandingPass(skillId: s.name, skillName: s.name, tier: tier, participants: participants, isLevelAppropriate: tier == .level))
                    }
                }

                let standingResult = scoreStandingTumbling(teamSize: teamSize, countAttemptingLevelPass: standingLevelCount, passes: standingPasses).categoryScore

                // Running passes
                var runningPasses: [RunningPass] = []
                var runningLevelCount = 0
                for s in snapshots {
                    if await self.isRunningTumblingSkill(s.name) {
                        let tier = SkillTier.from(difficulty: s.difficulty ?? "")
                        let participants = s.athleteCount
                        if tier == .level { runningLevelCount = max(runningLevelCount, participants) }
                        runningPasses.append(RunningPass(skillId: s.name, skillName: s.name, tier: tier, participants: participants, isLevelAppropriate: tier == .level))
                    }
                }
                let runningResultWrapped = scoreRunningTumbling(teamSize: teamSize, countAttemptingLevelPass: runningLevelCount, passes: runningPasses)
                let runningResult = runningResultWrapped.categoryScore

                // Stunts
                var stuntSkills: [StuntSkill] = []
                for s in snapshots {
                    if await self.isStuntSkill(s.name) {
                        let tier = SkillTier.from(difficulty: s.difficulty ?? "")
                        // For stunt groups: 1 stunt group = 1 skill instance (regardless of group size)
                        // For individual skills: 1 athlete = 1 skill instance
                        let participants = s.stuntGroupHasMembers ? 1 : s.athleteCount
                        stuntSkills.append(StuntSkill(skillId: s.name, skillName: s.name, tier: tier, participants: participants, isLevelAppropriate: tier == .level))
                    }
                }
                let stuntsWrapped = scoreStunts(teamSize: teamSize, skills: stuntSkills)
                let stuntsResult = stuntsWrapped.categoryScore

                // Tosses
                var tossSkills: [TossSkill] = []
                for s in snapshots {
                    if await self.isTossSkill(s.name) {
                        let tier = SkillTier.from(difficulty: s.difficulty ?? "")
                        // For stunt groups: 1 stunt group = 1 skill instance (regardless of group size)
                        // For individual skills: 1 athlete = 1 skill instance
                        let participants = s.stuntGroupHasMembers ? 1 : s.athleteCount
                        tossSkills.append(TossSkill(skillId: s.name, skillName: s.name, tier: tier, participants: participants, sectionId: s.sectionName ?? "Unknown", isLevelAppropriate: tier == .level))
                    }
                }
                let tossesResult = scoreTosses(teamSize: teamSize, tossSkills: tossSkills)

                // Jumps
                var jumpSkills: [JumpSkill] = []
                for s in snapshots {
                    if await self.isJumpSkill(s.name) {
                        let tier = SkillTier.from(difficulty: s.difficulty ?? "")
                        let participants = s.athleteCount
                        let isAdvanced = tier == .advanced || tier == .elite
                        jumpSkills.append(JumpSkill(skillId: s.name, skillName: s.name, tier: tier, participants: participants, sectionId: s.sectionName ?? "Unknown", isAdvanced: isAdvanced, isConnected: false, connectionGroup: nil))
                    }
                }
                let jumpsResult = scoreJumps(teamSize: teamSize, jumpSkills: jumpSkills)

                // Pyramid (reuse simplified logic by counting from snapshots)
                var pyramidNames: [String] = []
                var totalPyramidSkills = 0
                var levelPyramidCount = 0
                for s in snapshots {
                    if isPyramidSection(s.sectionName) {
                        pyramidNames.append(s.name)
                        totalPyramidSkills += 1
                        if (s.difficulty ?? "") == "Level Appropriate" { levelPyramidCount += 1 }
                    }
                }
                
                let pyramidResult = scorePyramid(teamSize: teamSize, pyramidSkills: pyramidNames, levelAppropriateCount: levelPyramidCount)

                // Guidance (reuse existing helper but we need only standing/running/stunts)
                let guidance = await self.generateScoringGuidance(standingScore: standingResult, runningScore: runningResult, stuntsScore: stuntsResult, teamSize: teamSize)

                return (standingResult, runningResult, stuntsResult, tossesResult, jumpsResult, pyramidResult, guidance, pyramidNames.sorted())
            }.value

            // Update UI on the main actor - only place where DispatchQueue.main.async should be used
            self.currentScore = RoutineScore(standingTumbling: standingTumblingScore, runningTumbling: runningTumblingScore, stunts: stuntsScore, tosses: tossesScore, jumps: jumpsScore, pyramid: pyramidScore)
            self.scoringGuidance = guidance
            self.pyramidSkills = pyramidSkillNames
        }
    }
    
    // MARK: - Skill Classification Helpers
    
    /// Check if a skill is standing tumbling
    private func isStandingTumblingSkill(_ skillName: String) -> Bool {
        return standingTumblingSkillNames.contains(skillName.uppercased())
    }
    
    /// Check if a skill is running tumbling
    private func isRunningTumblingSkill(_ skillName: String) -> Bool {
        return runningTumblingSkillNames.contains(skillName.uppercased())
    }
    
    /// Check if a skill is a stunt skill
    private func isStuntSkill(_ skillName: String) -> Bool {
        return stuntSkillNames.contains(skillName.uppercased())
    }
    
    /// Check if a skill is a toss skill
    private func isTossSkill(_ skillName: String) -> Bool {
        return tossSkillNames.contains(skillName.uppercased())
    }
    
    /// Check if a skill is a jump skill
    private func isJumpSkill(_ skillName: String) -> Bool {
        let upperSkillName = skillName.uppercased()
        return jumpSkillKeywords.contains { upperSkillName.contains($0) }
    }
    
    // MARK: - Guidance Generation
    
    /// Generate coaching guidance based on current scores
    private func generateScoringGuidance(standingScore: CategoryScore, runningScore: CategoryScore, stuntsScore: CategoryScore, teamSize: Int) -> [ScoringGuidance] {
        var guidance: [ScoringGuidance] = []
        
        let thresholds = standingTumblingThresholds(teamSize: teamSize)
        let buildingThresholds = buildingQuantityThresholds(teamSize: teamSize)
        
        // Standing Tumbling Guidance
        if standingScore.difficulty < 3.0 {
            if standingScore.difficulty < 2.5 {
                guidance.append(ScoringGuidance(
                    category: "Standing Tumbling",
                    message: "Need \(thresholds.majority) athletes to perform level-appropriate standing tumbling to reach 2.5 difficulty",
                    priority: .high
                ))
            }
            guidance.append(ScoringGuidance(
                category: "Standing Tumbling",
                message: "Need \(thresholds.most) athletes to perform level-appropriate standing tumbling to maximize at 3.0 difficulty",
                priority: .medium
            ))
        }
        
        if standingScore.degreeOfDifficulty < 1.0 {
            guidance.append(ScoringGuidance(
                category: "Standing Tumbling DoD",
                message: "Add different advanced/elite standing tumbling skills to maximize degree of difficulty (current: \(String(format: "%.1f", standingScore.degreeOfDifficulty))/1.0)",
                priority: .medium
            ))
        }
        
        if standingScore.percentage >= 90 {
            guidance.append(ScoringGuidance(
                category: "Standing Tumbling",
                message: "Excellent! Standing tumbling is nearly maximized (\(String(format: "%.1f", standingScore.percentage))%)",
                priority: .low
            ))
        }
        
        // Running Tumbling Guidance
        if runningScore.difficulty < 3.0 {
            if runningScore.difficulty < 2.5 {
                guidance.append(ScoringGuidance(
                    category: "Running Tumbling",
                    message: "Need \(thresholds.majority) athletes to perform level-appropriate running tumbling to reach 2.5 difficulty",
                    priority: .high
                ))
            }
            guidance.append(ScoringGuidance(
                category: "Running Tumbling",
                message: "Need \(thresholds.most) athletes to perform level-appropriate running tumbling to maximize at 3.0 difficulty",
                priority: .medium
            ))
        }
        
        if runningScore.degreeOfDifficulty < 1.0 {
            let currentDoD = runningScore.degreeOfDifficulty
            if currentDoD < 0.5 {
                guidance.append(ScoringGuidance(
                    category: "Running Tumbling DoD",
                    message: "Add elite running tumbling skills performed by MOST (\(thresholds.most) athletes) for 0.5 DoD points",
                    priority: .medium
                ))
            }
            if currentDoD < 0.3 {
                guidance.append(ScoringGuidance(
                    category: "Running Tumbling DoD",
                    message: "Add advanced running tumbling skills performed by MOST (\(thresholds.most) athletes) for 0.3 DoD points",
                    priority: .medium
                ))
            }
            
            // Max Participation guidance
            guidance.append(ScoringGuidance(
                category: "Running Tumbling Max",
                message: "Get MAX participation (\(thresholds.max) athletes) in running tumbling for additional 0.3-0.5 points",
                priority: .medium
            ))
        }
        
        if runningScore.percentage >= 90 {
            guidance.append(ScoringGuidance(
                category: "Running Tumbling",
                message: "Excellent! Running tumbling is nearly maximized (\(String(format: "%.1f", runningScore.percentage))%)",
                priority: .low
            ))
        }
        
        // Stunts Guidance
        if stuntsScore.difficulty < 4.5 {
            if stuntsScore.difficulty < 4.0 {
                if stuntsScore.difficulty < 3.5 {
                    guidance.append(ScoringGuidance(
                        category: "Stunts",
                        message: "Need MOST (\(buildingThresholds.most) groups) to perform 2 different level-appropriate stunt skills to reach 3.5 difficulty",
                        priority: .high
                    ))
                } else {
                    guidance.append(ScoringGuidance(
                        category: "Stunts",
                        message: "Need MOST (\(buildingThresholds.most) groups) to perform 3 different level-appropriate stunt skills to reach 4.0 difficulty",
                        priority: .high
                    ))
                }
            } else {
                guidance.append(ScoringGuidance(
                    category: "Stunts",
                    message: "Need MOST (\(buildingThresholds.most) groups) to perform 4 different level-appropriate stunt skills to maximize at 4.5 difficulty",
                    priority: .medium
                ))
            }
        }
        
        if stuntsScore.degreeOfDifficulty < 1.5 {
            let currentDoD = stuntsScore.degreeOfDifficulty
            guidance.append(ScoringGuidance(
                category: "Stunts DoD",
                message: "Add up to 4 different advanced/elite stunt skills performed by MOST for up to 0.8 DoD points (current: \(String(format: "%.1f", currentDoD - (currentDoD > 0.7 ? 0.7 : currentDoD > 0.5 ? 0.5 : currentDoD > 0.3 ? 0.3 : 0)))/0.8)",
                priority: .medium
            ))
            
            // Max Participation guidance for stunts
            let maxParticipationPoints = currentDoD > 0.7 ? 0.7 : currentDoD > 0.5 ? 0.5 : currentDoD > 0.3 ? 0.3 : 0
            if maxParticipationPoints < 0.7 {
                guidance.append(ScoringGuidance(
                    category: "Stunts Max",
                    message: "Get MAX participation (\(buildingThresholds.max) groups) in elite stunts for 0.7 points, or advanced stunts for 0.5 points",
                    priority: .medium
                ))
            }
        }
        
        if stuntsScore.percentage >= 90 {
            guidance.append(ScoringGuidance(
                category: "Stunts",
                message: "Excellent! Stunts are nearly maximized (\(String(format: "%.1f", stuntsScore.percentage))%)",
                priority: .low
            ))
        }
        
        return guidance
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