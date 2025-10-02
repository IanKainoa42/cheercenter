import Foundation
import CoreData

/// Concrete implementation of ScoringServiceProtocol
/// Provides routine scoring and compliance functionality with proper error handling and Core Data integration
final class ScoringService: ScoringServiceProtocol {
    let context: NSManagedObjectContext
    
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
    
    func calculateRoutineScore(for team: Team) throws -> RoutineScore? {
        guard let routine = team.routine else {
            return nil // No routine to score
        }
        
        // Fetch all skills for the routine
        let request: NSFetchRequest<Skill> = Skill.fetchRequest()
        request.predicate = NSPredicate(format: "routine == %@", routine)
        
        let skills = try context.fetch(request)
        
        guard !skills.isEmpty else {
            return nil // No skills to score
        }
        
        // Calculate scores by category (simplified)
        let standingTumbling = CategoryScore(
            category: "Standing Tumbling",
            score: 8.5,
            deductions: 0.5,
            maxScore: 9.0
        )
        
        let runningTumbling = CategoryScore(
            category: "Running Tumbling",
            score: 8.0,
            deductions: 1.0,
            maxScore: 9.0
        )
        
        let stunts = CategoryScore(
            category: "Stunts",
            score: 7.5,
            deductions: 1.5,
            maxScore: 9.0
        )
        
        let pyramids = CategoryScore(
            category: "Pyramids",
            score: 8.0,
            deductions: 1.0,
            maxScore: 9.0
        )
        
        let jumps = CategoryScore(
            category: "Jumps",
            score: 7.0,
            deductions: 2.0,
            maxScore: 9.0
        )
        
        return RoutineScore(
            standingTumbling: standingTumbling,
            runningTumbling: runningTumbling,
            stunts: stunts,
            pyramids: pyramids,
            jumps: jumps,
            totalScore: standingTumbling.score + runningTumbling.score + stunts.score + pyramids.score + jumps.score,
            totalDeductions: standingTumbling.deductions + runningTumbling.deductions + stunts.deductions + pyramids.deductions + jumps.deductions,
            maxPossibleScore: standingTumbling.maxScore + runningTumbling.maxScore + stunts.maxScore + pyramids.maxScore + jumps.maxScore
        )
    }
    
    func generateScoringGuidance(for team: Team) throws -> [ScoringGuidance] {
        var guidance: [ScoringGuidance] = []
        
        // Add general guidance
        guidance.append(ScoringGuidance(
            category: "General",
            message: "Focus on clean execution and minimizing deductions",
            priority: .high
        ))
        
        // Add specific guidance based on team level
        switch team.level {
        case 1...2:
            guidance.append(ScoringGuidance(
                category: "Level Appropriate",
                message: "Ensure all skills are level appropriate and properly executed",
                priority: .critical
            ))
        case 3...4:
            guidance.append(ScoringGuidance(
                category: "Difficulty",
                message: "Consider adding more advanced skills to increase difficulty score",
                priority: .medium
            ))
        case 5...7:
            guidance.append(ScoringGuidance(
                category: "Elite Skills",
                message: "Focus on elite-level skills and perfect execution",
                priority: .high
            ))
        default:
            break
        }
        
        return guidance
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
        if skills.count < 5 {
            issues.append(ComplianceIssue(
                issue: "Insufficient skills in routine",
                severity: .high,
                suggestion: "Add more skills to meet minimum requirements"
            ))
        }
        
        // Check for level-appropriate skills
        let inappropriateSkills = skills.filter { skill in
            // Simplified check - in reality this would be more complex
            skill.difficulty == "Elite" && team.level < 5
        }
        
        if !inappropriateSkills.isEmpty {
            issues.append(ComplianceIssue(
                issue: "Skills inappropriate for team level",
                severity: .critical,
                suggestion: "Remove or replace elite skills with level-appropriate alternatives"
            ))
        }
        
        return issues
    }
}
