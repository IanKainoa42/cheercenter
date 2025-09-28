import Foundation
import CoreData
import SwiftUI

// MARK: - Core Scoring Models

/// Represents the difficulty and degree of difficulty for a specific category
struct CategoryScore {
    let difficulty: Double
    let degreeOfDifficulty: Double
    let maxDifficulty: Double
    let maxDegreeOfDifficulty: Double
    
    var total: Double { difficulty + degreeOfDifficulty }
    var maxTotal: Double { maxDifficulty + maxDegreeOfDifficulty }
    var percentage: Double { maxTotal > 0 ? (total / maxTotal) * 100 : 0 }
}

/// Represents the complete scoring breakdown for a routine
struct RoutineScore {
    let standingTumbling: CategoryScore
    let runningTumbling: CategoryScore
    let stunts: CategoryScore
    let tosses: CategoryScore
    let jumps: CategoryScore
    let pyramid: CategoryScore
    
    var totalScore: Double {
        standingTumbling.total + runningTumbling.total + stunts.total + tosses.total + jumps.total + pyramid.total
    }
    
    var maxPossibleScore: Double {
        standingTumbling.maxTotal + runningTumbling.maxTotal + stunts.maxTotal + tosses.maxTotal + jumps.maxTotal + pyramid.maxTotal
    }
    
    var overallPercentage: Double {
        maxPossibleScore > 0 ? (totalScore / maxPossibleScore) * 100 : 0
    }
}

// MARK: - Team Quantity Thresholds

struct TumblingQuantity {
    let majority: Int
    let most: Int
    let max: Int
}

struct BuildingQuantity {
    let majority: Int
    let most: Int
    let max: Int
}

extension Comparable {
    func clamped(to range: ClosedRange<Self>) -> Self {
        min(max(self, range.lowerBound), range.upperBound)
    }
}

func standingTumblingThresholds(teamSize n: Int) -> TumblingQuantity {
    switch n {
    case 5...11:   return TumblingQuantity(majority: 5,  most: 6,  max: 10)
    case 12...17:  return TumblingQuantity(majority: 6,  most: 7,  max: 12)
    case 18...22:  return TumblingQuantity(majority: 9,  most: 10, max: 18)
    case 23...30:  return TumblingQuantity(majority: 11, most: 12, max: 22)
    case 31...38:  return TumblingQuantity(majority: 15, most: 16, max: 30)
    default:
        if n < 5 { return TumblingQuantity(majority: 3, most: 4, max: n) }
        return TumblingQuantity(
            majority: Int(Double(n) * 0.5).clamped(to: 1...n),
            most: Int(Double(n) * 0.6).clamped(to: 1...n),
            max: n
        )
    }
}

func buildingQuantityThresholds(teamSize n: Int) -> BuildingQuantity {
    switch n {
    case 5...11:   return BuildingQuantity(majority: 1, most: 2, max: 3)
    case 12...17:  return BuildingQuantity(majority: 2, most: 3, max: 4)
    case 18...22:  return BuildingQuantity(majority: 3, most: 4, max: 5)
    case 23...30:  return BuildingQuantity(majority: 4, most: 5, max: 6)
    case 31...38:  return BuildingQuantity(majority: 5, most: 6, max: 7)
    default:
        if n < 5 { return BuildingQuantity(majority: 1, most: 1, max: 1) }
        // For teams larger than 38, use proportional scaling
        return BuildingQuantity(
            majority: Int(Double(n) * 0.13).clamped(to: 1...n),
            most: Int(Double(n) * 0.16).clamped(to: 1...n),
            max: Int(Double(n) * 0.18).clamped(to: 1...n)
        )
    }
}

// MARK: - Standing Tumbling Scoring

/// Difficulty scores for standing tumbling
enum DifficultyScore: Double, CaseIterable {
    case base = 1.5
    case low = 2.0
    case mid = 2.5
    case high = 3.0
}

/// Skill tier classification
enum SkillTier: String, CaseIterable {
    case level = "Level Appropriate"
    case advanced = "Advanced Level Appropriate"
    case elite = "Elite Level Appropriate"
    
    var isAdvancedOrElite: Bool {
        return self == .advanced || self == .elite
    }
    
    static func from(difficulty: String) -> SkillTier {
        switch difficulty {
        case "Advanced Level Appropriate":
            return .advanced
        case "Elite Level Appropriate":
            return .elite
        default:
            return .level
        }
    }
}

/// Participation band for scoring
enum ParticipationBand: String, CaseIterable {
    case majority = "MAJORITY"
    case most = "MOST"
    case max = "MAX"
}

/// Standing tumbling pass with participation data
struct StandingPass {
    let skillId: String
    let skillName: String
    let tier: SkillTier
    let participants: Int
    let isLevelAppropriate: Bool
}

/// Key for DoD point lookup
struct DoDBandKey: Hashable {
    let passNumber: Int  // 1 or 2
    let tier: SkillTier
    let band: ParticipationBand
}

/// DoD point mapping based on official rubric
let standingDoDPoints: [DoDBandKey: Double] = [
    // Pass 1 (MAJORITY)
    DoDBandKey(passNumber: 1, tier: .level, band: .majority): 0.2,
    DoDBandKey(passNumber: 1, tier: .advanced, band: .majority): 0.4,
    DoDBandKey(passNumber: 1, tier: .elite, band: .majority): 0.4,
    
    // Pass 2 (MOST)
    DoDBandKey(passNumber: 2, tier: .advanced, band: .most): 0.4,
    DoDBandKey(passNumber: 2, tier: .elite, band: .most): 0.6
]

/// Calculate standing tumbling difficulty score
func standingTumblingDifficulty(teamSize: Int, countAttemptingLevelPass: Int) -> DifficultyScore {
    let thresholds = standingTumblingThresholds(teamSize: teamSize)
    
    if countAttemptingLevelPass >= thresholds.most {
        return .high  // 3.0
    } else if countAttemptingLevelPass >= thresholds.majority {
        return .mid   // 2.5
    } else {
        return .base  // 1.5
    }
}

/// Determine participation band for given count
func participationBand(for participants: Int, thresholds: TumblingQuantity) -> ParticipationBand? {
    if participants >= thresholds.max { return .max }
    if participants >= thresholds.most { return .most }
    if participants >= thresholds.majority { return .majority }
    return nil
}

/// Calculate standing tumbling degree of difficulty
func standingDoD(teamSize: Int, passes: [StandingPass]) -> Double {
    let thresholds = standingTumblingThresholds(teamSize: teamSize)
    
    // Group passes by skill ID and find best participation for each
    let bestBySkill = Dictionary(grouping: passes, by: { $0.skillId })
        .compactMapValues { group -> StandingPass? in
            group.max { a, b in
                let bandA = participationBand(for: a.participants, thresholds: thresholds)
                let bandB = participationBand(for: b.participants, thresholds: thresholds)
                
                func bandRank(_ band: ParticipationBand?) -> Int {
                    switch band {
                    case .max: return 3
                    case .most: return 2
                    case .majority: return 1
                    case .none: return 0
                    }
                }
                
                return bandRank(bandA) < bandRank(bandB)
            }
        }
    
    var totalDoD = 0.0
    
    // Pass 1: Find the highest tier skill with MAJORITY participation
    let majorityPasses = bestBySkill.values.filter { pass in
        guard let band = participationBand(for: pass.participants, thresholds: thresholds) else { return false }
        return band == .majority
    }
    
    if let pass1 = majorityPasses.max(by: { a, b in
        // Prioritize by tier: Elite > Advanced > Level
        func tierRank(_ tier: SkillTier) -> Int {
            switch tier {
            case .elite: return 3
            case .advanced: return 2
            case .level: return 1
            }
        }
        return tierRank(a.tier) < tierRank(b.tier)
    }) {
        let key = DoDBandKey(passNumber: 1, tier: pass1.tier, band: .majority)
        if let points = standingDoDPoints[key] {
            totalDoD += points
        }
        
        // Pass 2: Find the highest tier skill with MOST participation (different from Pass 1)
        let mostPasses = bestBySkill.values.filter { pass in
            guard let band = participationBand(for: pass.participants, thresholds: thresholds) else { return false }
            return band == .most && pass.skillId != pass1.skillId
        }
        
        if let pass2 = mostPasses.max(by: { a, b in
            // Prioritize by tier: Elite > Advanced > Level
            func tierRank(_ tier: SkillTier) -> Int {
                switch tier {
                case .elite: return 3
                case .advanced: return 2
                case .level: return 1
                }
            }
            return tierRank(a.tier) < tierRank(b.tier)
        }) {
            let key2 = DoDBandKey(passNumber: 2, tier: pass2.tier, band: .most)
            if let points2 = standingDoDPoints[key2] {
                totalDoD += points2
            }
        }
    }
    
    return min(totalDoD, 1.0)
}

/// Complete standing tumbling scoring result
struct StandingTumblingResult {
    let difficulty: DifficultyScore
    let degreeOfDifficulty: Double
    let maxDegreeOfDifficulty: Double = 1.0
    
    var categoryScore: CategoryScore {
        CategoryScore(
            difficulty: difficulty.rawValue,
            degreeOfDifficulty: degreeOfDifficulty,
            maxDifficulty: 3.0,
            maxDegreeOfDifficulty: maxDegreeOfDifficulty
        )
    }
}

/// Score standing tumbling for a routine
func scoreStandingTumbling(teamSize: Int, countAttemptingLevelPass: Int, passes: [StandingPass]) -> StandingTumblingResult {
    let difficulty = standingTumblingDifficulty(teamSize: teamSize, countAttemptingLevelPass: countAttemptingLevelPass)
    let dod = standingDoD(teamSize: teamSize, passes: passes)
    
    return StandingTumblingResult(difficulty: difficulty, degreeOfDifficulty: dod)
}

// MARK: - Running Tumbling Scoring

/// Running tumbling pass with participation data
struct RunningPass {
    let skillId: String
    let skillName: String
    let tier: SkillTier
    let participants: Int
    let isLevelAppropriate: Bool
}

/// Calculate running tumbling degree of difficulty (0-0.5)
func runningDoD(teamSize: Int, passes: [RunningPass]) -> Double {
    let thresholds = standingTumblingThresholds(teamSize: teamSize)
    
    // Find best MOST participation for Advanced/Elite skills
    let mostPasses = passes.filter { pass in
        pass.participants >= thresholds.most && pass.tier.isAdvancedOrElite
    }
    
    if let _ = mostPasses.first(where: { $0.tier == .elite }) {
        return 0.5  // Elite skill by MOST
    } else if mostPasses.contains(where: { $0.tier == .advanced }) {
        return 0.3  // Advanced skill by MOST
    }
    
    return 0.0
}

/// Calculate running tumbling max participation (0-0.5)
func runningMaxParticipation(teamSize: Int, passes: [RunningPass]) -> Double {
    let thresholds = standingTumblingThresholds(teamSize: teamSize)
    
    // Find best MAX participation
    let maxPasses = passes.filter { pass in
        pass.participants >= thresholds.max
    }
    
    if let _ = maxPasses.first(where: { $0.tier.isAdvancedOrElite }) {
        return 0.5  // Advanced/Elite skill by MAX
    } else if maxPasses.contains(where: { $0.tier == .level }) {
        return 0.3  // Level skill by MAX
    }
    
    return 0.0
}

/// Complete running tumbling scoring result
struct RunningTumblingResult {
    let difficulty: DifficultyScore
    let degreeOfDifficulty: Double
    let maxParticipation: Double
    let maxDegreeOfDifficulty: Double = 0.5
    let maxMaxParticipation: Double = 0.5
    
    var categoryScore: CategoryScore {
        CategoryScore(
            difficulty: difficulty.rawValue,
            degreeOfDifficulty: degreeOfDifficulty + maxParticipation,
            maxDifficulty: 3.0,
            maxDegreeOfDifficulty: maxDegreeOfDifficulty + maxMaxParticipation
        )
    }
}

/// Score running tumbling for a routine
func scoreRunningTumbling(teamSize: Int, countAttemptingLevelPass: Int, passes: [RunningPass]) -> RunningTumblingResult {
    let difficulty = standingTumblingDifficulty(teamSize: teamSize, countAttemptingLevelPass: countAttemptingLevelPass)
    let dod = runningDoD(teamSize: teamSize, passes: passes)
    let maxParticipation = runningMaxParticipation(teamSize: teamSize, passes: passes)
    
    return RunningTumblingResult(
        difficulty: difficulty, 
        degreeOfDifficulty: dod, 
        maxParticipation: maxParticipation
    )
}

// MARK: - Stunts Scoring

/// Stunt skill with participation data
struct StuntSkill {
    let skillId: String
    let skillName: String
    let tier: SkillTier
    let participants: Int
    let isLevelAppropriate: Bool
}

/// Stunt difficulty scores
enum StuntDifficultyScore: Double, CaseIterable {
    case two = 3.5    // MOST performs 2 different level skills
    case three = 4.0  // MOST performs 3 different level skills
    case four = 4.5   // MOST performs 4 different level skills
}

/// Calculate stunt difficulty score based on different level-appropriate skills
func stuntDifficulty(teamSize: Int, levelSkillsByMost: [StuntSkill]) -> StuntDifficultyScore {
    let thresholds = buildingQuantityThresholds(teamSize: teamSize)
    
    // Count different level-appropriate skills performed by MOST
    let differentLevelSkills = levelSkillsByMost.filter { skill in
        skill.participants >= thresholds.most && skill.isLevelAppropriate
    }
    
    // Group by skill ID to ensure they're different
    let uniqueSkills = Set(differentLevelSkills.map { $0.skillId })
    
    switch uniqueSkills.count {
    case 4...:
        return .four  // 4.5 points
    case 3:
        return .three // 4.0 points
    case 2:
        return .two   // 3.5 points
    default:
        return .two   // Default to lowest score
    }
}

/// Calculate stunt degree of difficulty (0-0.8 points)
/// 4 different skills by MOST, each worth 0.1 (Advanced) or 0.2 (Elite)
func stuntDoD(teamSize: Int, skills: [StuntSkill]) -> Double {
    let thresholds = buildingQuantityThresholds(teamSize: teamSize)
    
    // Find skills performed by MOST that are Advanced/Elite
    let mostSkills = skills.filter { skill in
        skill.participants >= thresholds.most && skill.tier.isAdvancedOrElite
    }
    
    // Group by skill ID and take best tier for each
    let skillsByType = Dictionary(grouping: mostSkills, by: { $0.skillId })
    let bestSkills = skillsByType.compactMapValues { group -> StuntSkill? in
        // Prioritize Elite over Advanced
        return group.first { $0.tier == .elite } ?? group.first { $0.tier == .advanced }
    }
    
    // Take up to 4 different skills, prioritizing Elite
    let sortedSkills = Array(bestSkills.values.sorted { a, b in
        if a.tier == .elite && b.tier != .elite { return true }
        if b.tier == .elite && a.tier != .elite { return false }
        return a.skillId < b.skillId // Consistent ordering
    }.prefix(4))
    
    var totalDoD = 0.0
    for skill in sortedSkills {
        switch skill.tier {
        case .elite:
            totalDoD += 0.2
        case .advanced:
            totalDoD += 0.1
        case .level:
            break // Level skills don't count for DoD
        }
    }
    
    return min(totalDoD, 0.8)
}

/// Calculate stunt max participation (0-0.7 points)
func stuntMaxParticipation(teamSize: Int, skills: [StuntSkill]) -> Double {
    let thresholds = buildingQuantityThresholds(teamSize: teamSize)
    
    // Check for Elite skill by MAX (0.7 points)
    let eliteByMax = skills.filter { skill in
        skill.participants >= thresholds.max && skill.tier == .elite
    }
    if !eliteByMax.isEmpty {
        return 0.7
    }
    
    // Check for Advanced skill by MAX OR Elite skill by MOST (0.5 points)
    let advancedByMax = skills.filter { skill in
        skill.participants >= thresholds.max && skill.tier == .advanced
    }
    let eliteByMost = skills.filter { skill in
        skill.participants >= thresholds.most && skill.tier == .elite
    }
    if !advancedByMax.isEmpty || !eliteByMost.isEmpty {
        return 0.5
    }
    
    // Check for Level skill by MAX OR Advanced skill by MOST (0.3 points)
    let levelByMax = skills.filter { skill in
        skill.participants >= thresholds.max && skill.tier == .level
    }
    let advancedByMost = skills.filter { skill in
        skill.participants >= thresholds.most && skill.tier == .advanced
    }
    if !levelByMax.isEmpty || !advancedByMost.isEmpty {
        return 0.3
    }
    
    return 0.0
}

/// Complete stunts scoring result
struct StuntsResult {
    let difficulty: StuntDifficultyScore
    let degreeOfDifficulty: Double
    let maxParticipation: Double
    let maxDegreeOfDifficulty: Double = 0.8
    let maxMaxParticipation: Double = 0.7
    
    var categoryScore: CategoryScore {
        CategoryScore(
            difficulty: difficulty.rawValue,
            degreeOfDifficulty: degreeOfDifficulty + maxParticipation,
            maxDifficulty: 4.5,
            maxDegreeOfDifficulty: maxDegreeOfDifficulty + maxMaxParticipation
        )
    }
}

/// Score stunts for a routine
func scoreStunts(teamSize: Int, skills: [StuntSkill]) -> StuntsResult {
    let difficulty = stuntDifficulty(teamSize: teamSize, levelSkillsByMost: skills)
    let dod = stuntDoD(teamSize: teamSize, skills: skills)
    let maxParticipation = stuntMaxParticipation(teamSize: teamSize, skills: skills)
    
    return StuntsResult(
        difficulty: difficulty,
        degreeOfDifficulty: dod,
        maxParticipation: maxParticipation
    )
}

// MARK: - Tosses Scoring

/// Toss skill with participation and section data
struct TossSkill {
    let skillId: String
    let skillName: String
    let tier: SkillTier
    let participants: Int
    let sectionId: String
    let isLevelAppropriate: Bool
}

/// Toss difficulty scores
enum TossDifficultyScore: Double, CaseIterable {
    case none = 1.0         // Doesn't meet requirements (minimum score)
    case anywhere = 1.5     // MAJORITY performs level toss anywhere in routine
    case sameSection = 2.0  // MAJORITY performs level toss in same section
}

/// Calculate toss difficulty score
func tossDifficulty(teamSize: Int, tossSkills: [TossSkill]) -> TossDifficultyScore {
    let thresholds = buildingQuantityThresholds(teamSize: teamSize)
    
    // Check for level-appropriate tosses by MAJORITY
    let levelTosses = tossSkills.filter { toss in
        toss.participants >= thresholds.majority && toss.isLevelAppropriate
    }
    
    if levelTosses.isEmpty {
        return .none
    }
    
    // Check if MAJORITY performs level tosses in same section
    let tossesBySection = Dictionary(grouping: levelTosses, by: { $0.sectionId })
    
    for (_, sectionTosses) in tossesBySection {
        let totalParticipants = sectionTosses.reduce(0) { max($0, $1.participants) }
        if totalParticipants >= thresholds.majority {
            return .sameSection  // 2.0 points
        }
    }
    
    // MAJORITY performs level tosses anywhere in routine
    return .anywhere  // 1.5 points
}

/// Score tosses for a routine
func scoreTosses(teamSize: Int, tossSkills: [TossSkill]) -> CategoryScore {
    let difficulty = tossDifficulty(teamSize: teamSize, tossSkills: tossSkills)
    
    return CategoryScore(
        difficulty: difficulty.rawValue,
        degreeOfDifficulty: 0.0,
        maxDifficulty: 2.0,
        maxDegreeOfDifficulty: 0.0
    )
}

// MARK: - Jumps Scoring

/// Jump skill with connection data
struct JumpSkill {
    let skillId: String
    let skillName: String
    let tier: SkillTier
    let participants: Int
    let sectionId: String
    let isAdvanced: Bool
    let isConnected: Bool  // Part of a connected sequence
    let connectionGroup: String?  // Identifier for connected sequence
}

/// Jump difficulty scores
enum JumpDifficultyScore: Double, CaseIterable {
    case none = 0.0  // Doesn't meet requirements
    case max = 2.0   // MAX performs required advanced jump combinations
}

/// Calculate jump difficulty score
func jumpDifficulty(teamSize: Int, jumpSkills: [JumpSkill]) -> JumpDifficultyScore {
    let thresholds = standingTumblingThresholds(teamSize: teamSize)
    
    // Find advanced jumps performed by MAX
    let advancedJumpsByMax = jumpSkills.filter { jump in
        jump.participants >= thresholds.max && jump.isAdvanced
    }
    
    if advancedJumpsByMax.isEmpty {
        return .none
    }
    
    // Group by connection group to find connected sequences
    let connectedGroups = Dictionary(grouping: advancedJumpsByMax, by: { $0.connectionGroup ?? $0.skillId })
    
    for (_, groupJumps) in connectedGroups {
        let connectedJumps = groupJumps.filter { $0.isConnected }
        let additionalJumps = groupJumps.filter { !$0.isConnected }
        
        // Check for 3 connected advanced jumps
        if connectedJumps.count >= 3 {
            return .max  // 2.0 points
        }
        
        // Check for 2 connected + 1 additional advanced jump
        if connectedJumps.count >= 2 && additionalJumps.count >= 1 {
            return .max  // 2.0 points
        }
    }
    
    return .none
}

/// Score jumps for a routine
func scoreJumps(teamSize: Int, jumpSkills: [JumpSkill]) -> CategoryScore {
    // Per product decision: teams typically max jump difficulty.
    // Assume requirement satisfied (3 connected or 2+1 advanced) and award max difficulty.
    return CategoryScore(
        difficulty: JumpDifficultyScore.max.rawValue,
        degreeOfDifficulty: 0.0,
        maxDifficulty: 2.0,
        maxDegreeOfDifficulty: 0.0
    )
}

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
    
    /// Score a complete routine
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
            let (standingTumblingScore, runningTumblingScore, stuntsScore, tossesScore, jumpsScore, pyramidScore, guidance): (CategoryScore, CategoryScore, CategoryScore, CategoryScore, CategoryScore, CategoryScore, [ScoringGuidance]) = await Task.detached(priority: .userInitiated) { [snapshots, teamSize] in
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
                    if (s.sectionName ?? "").lowercased().contains("pyramid") {
                        pyramidNames.append(s.name)
                        totalPyramidSkills += 1
                        if (s.difficulty ?? "") == "Level Appropriate" { levelPyramidCount += 1 }
                    }
                }
                // Recreate the same scoring as scorePyramidForRoutine using extracted values
                let reachedHigh = levelPyramidCount >= 4
                let rangeMin: Double = reachedHigh ? 3.5 : 3.0
                let rangeMax: Double = reachedHigh ? 4.0 : 3.5
                let clampedCount = min(max(totalPyramidSkills, 0), 30)
                let progress = Double(clampedCount) / 30.0
                let pyramidDifficulty = rangeMin + (rangeMax - rangeMin) * progress
                let pyramidResult = CategoryScore(difficulty: pyramidDifficulty, degreeOfDifficulty: 0.0, maxDifficulty: 4.0, maxDegreeOfDifficulty: 0.0)

                // Guidance (reuse existing helper but we need only standing/running/stunts)
                let guidance = await self.generateScoringGuidance(standingScore: standingResult, runningScore: runningResult, stuntsScore: stuntsResult, teamSize: teamSize)

                return (standingResult, runningResult, stuntsResult, tossesResult, jumpsResult, pyramidResult, guidance)
            }.value

            // Update UI on the main actor
            self.currentScore = RoutineScore(standingTumbling: standingTumblingScore, runningTumbling: runningTumblingScore, stunts: stuntsScore, tosses: tossesScore, jumps: jumpsScore, pyramid: pyramidScore)
            self.scoringGuidance = guidance
        }
    }
    
    /// Score standing tumbling for a routine
    private func scoreStandingTumblingForRoutine(routine: Routine, teamSize: Int) -> CategoryScore {
        guard let skills = routine.skills as? Set<Skill> else {
            return CategoryScore(difficulty: 1.5, degreeOfDifficulty: 0, maxDifficulty: 3.0, maxDegreeOfDifficulty: 1.0)
        }
        
        var allStandingPasses: [StandingPass] = []
        var levelAppropriateCount = 0
        
        for skill in skills {
            guard let skillName = skill.name,
                  let difficulty = skill.difficulty,
                  isStandingTumblingSkill(skillName) else { continue }
            
            let tier = SkillTier.from(difficulty: difficulty)
            let participants = getSkillParticipants(skill: skill)
            let isLevelAppropriate = tier == .level
            
            if isLevelAppropriate {
                levelAppropriateCount = max(levelAppropriateCount, participants)
            }
            
            let pass = StandingPass(
                skillId: skillName,
                skillName: skillName,
                tier: tier,
                participants: participants,
                isLevelAppropriate: isLevelAppropriate
            )
            
            allStandingPasses.append(pass)
        }
        
        let result = scoreStandingTumbling(
            teamSize: teamSize,
            countAttemptingLevelPass: levelAppropriateCount,
            passes: allStandingPasses
        )
        
        return result.categoryScore
    }
    
    /// Score running tumbling for a routine
    private func scoreRunningTumblingForRoutine(routine: Routine, teamSize: Int) -> CategoryScore {
        guard let skills = routine.skills as? Set<Skill> else {
            return CategoryScore(difficulty: 1.5, degreeOfDifficulty: 0, maxDifficulty: 3.0, maxDegreeOfDifficulty: 1.0)
        }
        
        var allRunningPasses: [RunningPass] = []
        var levelAppropriateCount = 0
        
        for skill in skills {
            guard let skillName = skill.name,
                  let difficulty = skill.difficulty,
                  isRunningTumblingSkill(skillName) else { continue }
            
            let tier = SkillTier.from(difficulty: difficulty)
            let participants = getSkillParticipants(skill: skill)
            let isLevelAppropriate = tier == .level
            
            if isLevelAppropriate {
                levelAppropriateCount = max(levelAppropriateCount, participants)
            }
            
            let pass = RunningPass(
                skillId: skillName,
                skillName: skillName,
                tier: tier,
                participants: participants,
                isLevelAppropriate: isLevelAppropriate
            )
            
            allRunningPasses.append(pass)
        }
        
        let result = scoreRunningTumbling(
            teamSize: teamSize,
            countAttemptingLevelPass: levelAppropriateCount,
            passes: allRunningPasses
        )
        
        return result.categoryScore
    }
    
    /// Score stunts for a routine
    private func scoreStuntsForRoutine(routine: Routine, teamSize: Int) -> CategoryScore {
        guard let skills = routine.skills as? Set<Skill> else {
            return CategoryScore(difficulty: 3.5, degreeOfDifficulty: 0, maxDifficulty: 4.5, maxDegreeOfDifficulty: 1.5)
        }
        
        var allStuntSkills: [StuntSkill] = []
        
        for skill in skills {
            guard let skillName = skill.name,
                  let difficulty = skill.difficulty,
                  isStuntSkill(skillName) else { continue }
            
            let tier = SkillTier.from(difficulty: difficulty)
            let participants = getSkillParticipants(skill: skill)
            let isLevelAppropriate = tier == .level
            
            let stuntSkill = StuntSkill(
                skillId: skillName,
                skillName: skillName,
                tier: tier,
                participants: participants,
                isLevelAppropriate: isLevelAppropriate
            )
            
            allStuntSkills.append(stuntSkill)
        }
        
        let result = scoreStunts(teamSize: teamSize, skills: allStuntSkills)
        return result.categoryScore
    }
    
    /// Score tosses for a routine
    private func scoreTossesForRoutine(routine: Routine, teamSize: Int) -> CategoryScore {
        guard let skills = routine.skills as? Set<Skill> else {
            return CategoryScore(difficulty: 1.0, degreeOfDifficulty: 0, maxDifficulty: 2.0, maxDegreeOfDifficulty: 0.0)
        }
        
        var allTossSkills: [TossSkill] = []
        
        for skill in skills {
            guard let skillName = skill.name,
                  let difficulty = skill.difficulty,
                  isTossSkill(skillName) else { continue }
            
            let tier = SkillTier.from(difficulty: difficulty)
            let participants = getSkillParticipants(skill: skill)
            let isLevelAppropriate = tier == .level
            
            let tossSkill = TossSkill(
                skillId: skillName,
                skillName: skillName,
                tier: tier,
                participants: participants,
                sectionId: skill.sectionName ?? "Unknown",
                isLevelAppropriate: isLevelAppropriate
            )
            
            allTossSkills.append(tossSkill)
        }
        
        return scoreTosses(teamSize: teamSize, tossSkills: allTossSkills)
    }
    
    /// Score jumps for a routine
    private func scoreJumpsForRoutine(routine: Routine, teamSize: Int) -> CategoryScore {
        guard let skills = routine.skills as? Set<Skill> else {
            return CategoryScore(difficulty: 0.0, degreeOfDifficulty: 0, maxDifficulty: 2.0, maxDegreeOfDifficulty: 0.0)
        }
        
        var allJumpSkills: [JumpSkill] = []
        
        for skill in skills {
            guard let skillName = skill.name,
                  let difficulty = skill.difficulty,
                  isJumpSkill(skillName) else { continue }
            
            let tier = SkillTier.from(difficulty: difficulty)
            let participants = getSkillParticipants(skill: skill)
            let isAdvanced = tier == .advanced || tier == .elite
            
            // For now, treat all jumps as individual (not connected)
            // This would need to be enhanced to detect connected sequences
            let jumpSkill = JumpSkill(
                skillId: skillName,
                skillName: skillName,
                tier: tier,
                participants: participants,
                sectionId: skill.sectionName ?? "Unknown",
                isAdvanced: isAdvanced,
                isConnected: false,  // Would need logic to detect connections
                connectionGroup: nil
            )
            
            allJumpSkills.append(jumpSkill)
        }
        
        return scoreJumps(teamSize: teamSize, jumpSkills: allJumpSkills)
    }
    
    // MARK: - Pyramid Scoring (Simplified)
    
    /// Score pyramid difficulty based on total pyramid skills and level-appropriate count
    /// - Rules:
    ///   - If 4+ level appropriate pyramid skills exist anywhere, difficulty is in high range (3.5 - 4.0)
    ///   - Else, force into mid range (3.0 - 3.5)
    ///   - Max difficulty (top of the chosen range) is achieved when total pyramid skills >= 30
    private func scorePyramidForRoutine(routine: Routine, teamSize: Int) -> CategoryScore {
        guard let skills = routine.skills as? Set<Skill> else {
            return CategoryScore(difficulty: 3.0, degreeOfDifficulty: 0, maxDifficulty: 4.0, maxDegreeOfDifficulty: 0.0)
        }
        
        var names: [String] = []
        var totalSkills = 0
        var levelAppropriateCount = 0
        
        for skill in skills {
            let sectionName = skill.sectionName?.lowercased() ?? ""
            guard sectionName.contains("pyramid") else { continue }
            
            if let name = skill.name { names.append(name) }
            totalSkills += 1
            if let difficulty = skill.difficulty, difficulty == "Level Appropriate" {
                levelAppropriateCount += 1
            }
        }
        
        // Expose names for UI listing
        DispatchQueue.main.async { [weak self] in
            self?.pyramidSkills = names.sorted()
        }
        
        // Determine range and interpolate within range based on total count up to 30
        let reachedHigh = levelAppropriateCount >= 4
        let rangeMin: Double = reachedHigh ? 3.5 : 3.0
        let rangeMax: Double = reachedHigh ? 4.0 : 3.5
        
        let clampedCount = min(max(totalSkills, 0), 30)
        let progress = Double(clampedCount) / 30.0
        let difficulty = rangeMin + (rangeMax - rangeMin) * progress
        
        return CategoryScore(
            difficulty: difficulty,
            degreeOfDifficulty: 0.0,
            maxDifficulty: 4.0,
            maxDegreeOfDifficulty: 0.0
        )
    }
    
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
    
    /// Get number of skill instances for a skill
    private func getSkillParticipants(skill: Skill) -> Int {
        if isStuntSkill(skill.name ?? "") || isTossSkill(skill.name ?? "") {
            // For stunt and toss skills, count stunt group instances (1 group = 1 skill instance)
            if let stuntGroups = skill.stuntGroups as? Set<StuntGroup> {
                return stuntGroups.count
            }
            return 0
        } else {
            // For individual skills (tumbling, jumps), count assigned athletes (1 athlete = 1 skill instance)
            return skill.athletes?.count ?? 0
        }
    }
    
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

// MARK: - Extensions

extension CategoryScore {
    var isMaximized: Bool { percentage >= 95.0 }
    var needsImprovement: Bool { percentage < 70.0 }
    
    var status: String {
        if isMaximized { return "Maximized" }
        if needsImprovement { return "Needs Improvement" }
        return "Good"
    }
}

