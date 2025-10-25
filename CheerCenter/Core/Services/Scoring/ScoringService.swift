import CoreData
import Foundation
import SwiftUI

/// Concrete implementation of ScoringServiceProtocol
/// Provides routine scoring and compliance functionality with proper error handling and Core Data integration
class ScoringService: DataServiceProtocol {
    /// A private struct to hold the results of skill categorization.
    private struct SkillCategorizationData {
        let standingTumblingSkills: Set<String>
        let runningTumblingSkills: Set<String>
        let stuntSkills: Set<String>
        let tossSkills: Set<String>
    }

    let context: NSManagedObjectContext

    // MARK: - Cached Data
    
    // Cached skill sets for performance
    private var standingTumblingSkillNames: Set<String> = []
    private var runningTumblingSkillNames: Set<String> = []
    private var stuntSkills: Set<String> = []
    private var tossSkills: Set<String> = []
    private var isInitialized = false
    
    init(context: NSManagedObjectContext) {
        self.context = context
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
    
    func calculateRoutineScore(for team: Team) async throws -> RoutineScore? {
        guard let routine = team.routine else {
            return nil // No routine to score
        }
        
        // Fetch all skills for the routine
        let skills = try fetchSkillsForRoutine(routine)
        
        guard !skills.isEmpty else {
            return nil // No skills to score
        }
        
        // Ensure classifier data is ready even if async init hasn't finished
        let classifier = await ensureClassifierReady(using: skills)

        // Create team snapshot for pure calculations
        let teamSnapshot = createTeamSnapshot(from: team, skills: skills)
        
        // Use pure calculation functions from PureScoringCalculations
        // Assuming CheerCenter.calculateRoutineScore returns RoutineScore
        return CheerCenter.calculateRoutineScore(teamSnapshot: teamSnapshot, classifier: classifier)
    }
    
    func generateScoringGuidance(for team: Team) async throws -> [ScoringGuidance] {
        guard let routine = team.routine else {
            return [ScoringGuidance(category: "General", message: "No routine found for team", priority: .high)]
        }
        
        // Fetch all skills for the routine
        let skills = try fetchSkillsForRoutine(routine)
        
        guard !skills.isEmpty else {
            return [ScoringGuidance(category: "General", message: "No skills found in routine", priority: .high)]
        }
        
        // Ensure classifier data is ready even if async init hasn't finished
        let classifier = await ensureClassifierReady(using: skills)

        // Create team snapshot and classifier
        let teamSnapshot = createTeamSnapshot(from: team, skills: skills)
        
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
                severity: .high,
                suggestion: "Create a routine before validation"
            ))
            return issues
        }
        
        // Fetch all skills for the routine
        let request: NSFetchRequest<Skill> = Skill.fetchRequest()
        request.predicate = NSPredicate(format: "routine == %@", routine)
        
        let skills = try context.fetch(request)
        
        // Check for minimum skill count
        if skills.count < AppConfiguration.Scoring.minimumSkillsRequired {
            issues.append(ComplianceIssue(
                issue: "Insufficient skills in routine",
                severity: .high,
                suggestion: "Add more skills to meet minimum requirements (\(AppConfiguration.Scoring.minimumSkillsRequired) required)"
            ))
        }
        
        // Check for level-appropriate skills
        let inappropriateSkills = skills.filter { skill in
            guard let difficulty = skill.difficulty else { return false }
            return difficulty == "Elite" && team.level < AppConfiguration.Scoring.eliteLevelThreshold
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
        let missingCategories = AppConfiguration.Scoring.requiredCategories.filter { !categorySkills.contains($0) }
        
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
                
                await MainActor.run { [weak self] in
                    guard let self = self else { return }
                    self.standingTumblingSkillNames = categorizedSkills.standingTumblingSkills
                    self.runningTumblingSkillNames = categorizedSkills.runningTumblingSkills
                    self.stuntSkills = categorizedSkills.stuntSkills
                    self.tossSkills = categorizedSkills.tossSkills
                    self.isInitialized = true
                }
            } catch {
                // Fallback to empty sets if loading fails
                    await MainActor.run { [weak self] in
                    guard let self = self else { return }
                    self.standingTumblingSkillNames = []
                    self.runningTumblingSkillNames = [] // Corrected from empty array
                    self.stuntSkills = []
                    self.tossSkills = []
                    self.isInitialized = true
                }
            }
        }
    }
    
    private func createTeamSnapshot(from team: Team, skills: [Skill]) -> TeamSnapshot {
        let teamSize = team.athletes?.count ?? 0
        
        let skillSnapshots = skills.compactMap { skill -> SkillSnapshot? in
            guard let name = skill.name, !name.isEmpty else { return nil } // Use non-optional name
            
            let difficulty = skill.difficulty
            let sectionName = skill.sectionName
            var stuntGroupHasMembers = false
            
            if let stuntGroups = skill.stuntGroups as? Set<StuntGroup> {
                stuntGroupHasMembers = stuntGroups.contains { group in
                    group.flyer != nil || group.spotter != nil || group.mainBase != nil ||
                    group.sideBase != nil || group.frontSpot != nil
                }
            }
            
            let athleteCount = skill.athletes?.count ?? 0
            
            return SkillSnapshot(
                name: name,
                difficulty: difficulty ?? "Level Appropriate",
                sectionName: sectionName,
                stuntGroupHasMembers: stuntGroupHasMembers,
                athleteCount: athleteCount
            )
        }
        
        return TeamSnapshot(size: teamSize, skills: skillSnapshots)
    }
    
    private func createSkillClassifier() -> SkillClassifier {   
        SkillClassifier(
            standingTumbling: standingTumblingSkillNames,
            runningTumbling: runningTumblingSkillNames,
            stunts: stuntSkills,
            tosses: tossSkills,
            jumpKeywords: AppConfiguration.Scoring.jumpSkillKeywords
        )
    }
    
    /// Ensures classifier data is available. If async preload isn't finished yet,
    /// lazily builds classification sets from the provided skills.
    private func ensureClassifierReady(using skills: [Skill]) async -> SkillClassifier {
        guard !isInitialized else { return createSkillClassifier() }
        let categorized = await Task.detached(priority: .utility) { [self] in
            self.categorizeSkills(skills)
        }.value
        await MainActor.run { [weak self] in
            guard let self = self else { return }
            self.standingTumblingSkillNames = categorized.standingTumblingSkills
            self.runningTumblingSkillNames = categorized.runningTumblingSkills
            self.stuntSkills = categorized.stuntSkills
            self.tossSkills = categorized.tossSkills
            self.isInitialized = true
        }
        return createSkillClassifier()
    }
    
    /// Fetches all skills for a given routine
    private func fetchSkillsForRoutine(_ routine: Routine) throws -> [Skill] {
        let request: NSFetchRequest<Skill> = Skill.fetchRequest()
        request.predicate = NSPredicate(format: "routine == %@", routine)
        return try context.fetch(request)
    }
    
    /// Categorizes skills in a single pass for efficiency
    private func categorizeSkills(_ skills: [Skill]) -> SkillCategorizationData {
        var standingTumblingSkills: Set<String> = []
        var runningTumblingSkills: Set<String> = []   
        var stuntSkills: Set<String> = []
        var tossSkills: Set<String> = []
        
        for skill in skills {
            guard let name = skill.name, let sectionName = skill.sectionName else { continue }
            
            let upperSectionName = sectionName.uppercased() // Use uppercased for consistency
            let upperSkillName = name.uppercased()
            
            if upperSectionName.contains("STANDING") || upperSectionName.contains("TUMBLING") {
                if upperSkillName.contains("RUNNING") || upperSkillName.contains("PASS") {
                    runningTumblingSkills.insert(upperSkillName)
                } else {
                    standingTumblingSkills.insert(upperSkillName)
                }
            } else if upperSectionName.contains("STUNT") {
                stuntSkills.insert(upperSkillName)
            } else if upperSectionName.contains("TOSS") {
                tossSkills.insert(upperSkillName)
            }
        }
        
        return SkillCategorizationData(
            standingTumblingSkills: standingTumblingSkills,
            runningTumblingSkills: runningTumblingSkills,
            stuntSkills: stuntSkills,
            tossSkills: tossSkills
        )
    }
}
