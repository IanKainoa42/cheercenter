import Foundation
import CoreData
import SwiftUI

/// Concrete implementation of ScoringServiceProtocol
/// Provides routine scoring and compliance functionality with proper error handling and Core Data integration
class ScoringService: ScoringServiceProtocol {
    let context: NSManagedObjectContext
    
    // MARK: - Constants
    
    private static let minimumSkillsRequired = 5
    private static let jumpSkillKeywords = ["JUMP", "TOE TOUCH", "PIKE", "HURDLER", "FRONT", "SIDE", "SWITCH", "DOUBLE", "TRIPLE"]
    private static let requiredCategories = ["Standing Tumbling", "Running Tumbling", "Stunts", "Jumps"]
    private static let eliteLevelThreshold = 5
    
    // MARK: - Cached Data
    
    // Cached skill sets for performance
    private var standingTumblingSkillNames: Set<String> = []
    private var runningTumblingSkillNames: Set<String> = []
    private var stuntSkillNames: Set<String> = []
    private var tossSkillNames: Set<String> = []
    private var isInitialized = false
    
    init(context: NSManagedObjectContext) {
        self.context = context
        loadSkillsAsync()
    }
    
    // MARK: - DataServiceProtocol Implementation
    
    func save() throws {
        guard context.hasChanges else { return }
        try context.save()
    }
    
    func rollback() {
        context.rollback()
    }
    
    func refresh<T: NSManagedObject>(_ object: T) {
        context.refresh(object, mergeChanges: false)
    }
    
    // MARK: - ScoringServiceProtocol Implementation
    
    func calculateRoutineScore(for team: Team) throws -> RoutineScore? {
        guard let routine = team.routine else {
            return nil // No routine to score
        }
        
        // Fetch all skills for the routine
        let skills = try fetchSkillsForRoutine(routine)
        
        guard !skills.isEmpty else {
            return nil // No skills to score
        }
        
        // Ensure classifier data is ready even if async init hasn't finished
        ensureClassifierReady(using: skills)

        // Create team snapshot for pure calculations
        let teamSnapshot = createTeamSnapshot(from: team, skills: skills)
        let classifier = createSkillClassifier()
        
        // Use pure calculation functions from PureScoringCalculations
        return CheerCenter.calculateRoutineScore(teamSnapshot: teamSnapshot, classifier: classifier)
    }
    
    func generateScoringGuidance(for team: Team) throws -> [ScoringGuidance] {
        guard let routine = team.routine else {
            return [ScoringGuidance(
                category: "General",
                message: "No routine found for team",
                priority: .high
            )]
        }
        
        // Fetch all skills for the routine
        let skills = try fetchSkillsForRoutine(routine)
        
        guard !skills.isEmpty else {
            return [ScoringGuidance(
                category: "General",
                message: "No skills found in routine",
                priority: .high
            )]
        }
        
        // Ensure classifier data is ready even if async init hasn't finished
        ensureClassifierReady(using: skills)

        // Create team snapshot and classifier
        let teamSnapshot = createTeamSnapshot(from: team, skills: skills)
        let classifier = createSkillClassifier()
        
        // Calculate scores first
        let score = CheerCenter.calculateRoutineScore(teamSnapshot: teamSnapshot, classifier: classifier)
        
        // Generate guidance based on actual scores
        return CheerCenter.generateScoringGuidance(
            standingScore: score.standingTumbling,
            runningScore: score.runningTumbling,
            stuntsScore: score.stunts,
            teamSize: teamSnapshot.size
        )
    }
    
    func validateRoutineCompliance(for team: Team) throws -> [ComplianceIssue] {
        var issues: [ComplianceIssue] = []
        
        guard let routine = team.routine else {
            issues.append(ComplianceIssue(
                issue: "No routine found for team",
                severity: .critical,
                suggestion: "Create a routine before validation"
            ))
            return issues
        }
        
        // Fetch all skills for the routine
        let request: NSFetchRequest<Skill> = Skill.fetchRequest()
        request.predicate = NSPredicate(format: "routine == %@", routine)
        
        let skills = try context.fetch(request)
        
        // Check for minimum skill count
        if skills.count < Self.minimumSkillsRequired {
            issues.append(ComplianceIssue(
                issue: "Insufficient skills in routine",
                severity: .high,
                suggestion: "Add more skills to meet minimum requirements (\(Self.minimumSkillsRequired) required)"
            ))
        }
        
        // Check for level-appropriate skills
        let inappropriateSkills = skills.filter { skill in
            guard let difficulty = skill.difficulty else { return false }
            return difficulty == "Elite" && team.level < Self.eliteLevelThreshold
        }
        
        if !inappropriateSkills.isEmpty {
            issues.append(ComplianceIssue(
                issue: "Skills inappropriate for team level",
                severity: .critical,
                suggestion: "Remove or replace elite skills with level-appropriate alternatives"
            ))
        }
        
        // Check for required categories
        let categorySkills = Set(skills.compactMap { $0.sectionName })
        let missingCategories = Self.requiredCategories.filter { !categorySkills.contains($0) }
        
        if !missingCategories.isEmpty {
            issues.append(ComplianceIssue(
                issue: "Missing required skill categories: \(missingCategories.joined(separator: ", "))",
                severity: .high,
                suggestion: "Add skills from missing categories to complete routine"
            ))
        }
        
        return issues
    }
    
    // MARK: - Private Helper Methods
    
    private func loadSkillsAsync() {
        Task { [weak self] in
            guard let self = self else { return }
            
            do {
                // Load skills from database
                let request: NSFetchRequest<Skill> = Skill.fetchRequest()
                let allSkills = try context.fetch(request)
                
                // Categorize skills in single pass for efficiency
                let categorizedSkills = categorizeSkills(allSkills)
                
                await MainActor.run {
                    self.standingTumblingSkillNames = categorizedSkills.standing
                    self.runningTumblingSkillNames = categorizedSkills.running
                    self.stuntSkillNames = categorizedSkills.stunts
                    self.tossSkillNames = categorizedSkills.tosses
                    self.isInitialized = true
                }
            } catch {
                // Fallback to empty sets if loading fails
                await MainActor.run {
                    self.isInitialized = true
                }
            }
        }
    }
    
    private func createTeamSnapshot(from team: Team, skills: [Skill]) -> TeamSnapshot {
        let teamSize = team.athletes?.count ?? 0
        
        let skillSnapshots = skills.compactMap { skill -> SkillSnapshot? in
            guard let name = skill.name, !name.isEmpty else { return nil }
            
            let difficulty = skill.difficulty
            let sectionName = skill.sectionName
            var stuntGroupHasMembers = false
            var stuntGroupCount = 0
            
            if let stuntGroups = skill.stuntGroups as? Set<StuntGroup> {
                stuntGroupCount = stuntGroups.count
                stuntGroupHasMembers = stuntGroups.contains { group in
                    group.flyer != nil || group.spotter != nil || group.mainBase != nil || 
                    group.sideBase != nil || group.frontSpot != nil
                }
            }
            
            let athleteCount = skill.athletes?.count ?? 0
            
            return SkillSnapshot(
                name: name,
                difficulty: difficulty,
                sectionName: sectionName,
                stuntGroupHasMembers: stuntGroupHasMembers,
                stuntGroupCount: stuntGroupCount,
                athleteCount: athleteCount
            )
        }
        
        return TeamSnapshot(size: teamSize, skills: skillSnapshots)
    }
    
    private func createSkillClassifier() -> SkillClassifier {
        return SkillClassifier(
            standingTumbling: standingTumblingSkillNames,
            runningTumbling: runningTumblingSkillNames,
            stunts: stuntSkillNames,
            tosses: tossSkillNames,
            jumpKeywords: Self.jumpSkillKeywords
        )
    }
    
    /// Ensures classifier data is available. If async preload isn't finished yet,
    /// lazily builds classification sets from the provided skills.
    private func ensureClassifierReady(using skills: [Skill]) {
        guard !isInitialized else { return }
        let categorized = categorizeSkills(skills)
        self.standingTumblingSkillNames = categorized.standing
        self.runningTumblingSkillNames = categorized.running
        self.stuntSkillNames = categorized.stunts
        self.tossSkillNames = categorized.tosses
        self.isInitialized = true
    }
    
    /// Fetches all skills for a given routine
    private func fetchSkillsForRoutine(_ routine: Routine) throws -> [Skill] {
        let request: NSFetchRequest<Skill> = Skill.fetchRequest()
        request.predicate = NSPredicate(format: "routine == %@", routine)
        return try context.fetch(request)
    }
    
    /// Categorizes skills in a single pass for efficiency
    private func categorizeSkills(_ skills: [Skill]) -> (standing: Set<String>, running: Set<String>, stunts: Set<String>, tosses: Set<String>) {
        var standing: Set<String> = []
        var running: Set<String> = []
        var stunts: Set<String> = []
        var tosses: Set<String> = []
        
        for skill in skills {
            guard let name = skill.name, let sectionName = skill.sectionName else { continue }
            
            let upperSectionName = sectionName.uppercased()
            let upperSkillName = name.uppercased()
            
            if upperSectionName.contains("STANDING") || upperSectionName.contains("TUMBLING") {
                if upperSkillName.contains("RUNNING") || upperSkillName.contains("PASS") {
                    running.insert(upperSkillName)
                } else {
                    standing.insert(upperSkillName)
                }
            } else if upperSectionName.contains("STUNT") {
                stunts.insert(upperSkillName)
            } else if upperSectionName.contains("TOSS") {
                tosses.insert(upperSkillName)
            }
        }
        
        return (standing, running, stunts, tosses)
    }
}

// MARK: - Error Types

enum ScoringServiceError: LocalizedError {
    case notInitialized
    case fetchFailed(Error)
    case calculationFailed(Error)
    
    var errorDescription: String? {
        switch self {
        case .notInitialized:
            return "Scoring service is not yet initialized"
        case .fetchFailed(let error):
            return "Failed to fetch data: \(error.localizedDescription)"
        case .calculationFailed(let error):
            return "Failed to calculate score: \(error.localizedDescription)"
        }
    }
}
