import CoreData
import Foundation

/// Service for counting skills across categories and difficulty levels
class SkillCountingService: ObservableObject {
    static let shared = SkillCountingService()
    
    private init() {}
    
    /// Count skills by category and difficulty for a routine
    func countSkills(for routine: Routine) -> [CategorySkillCount] {
        guard let skills = routine.skills as? Set<Skill> else { return [] }
        
        var categoryCounts: [String: (levelAppropriate: Int, advanced: Int, elite: Int)] = [:]
        
        for skill in skills {
            let categoryName = skill.sectionName ?? "Unassigned"
            var current = categoryCounts[categoryName] ?? (0, 0, 0)
            
            // Count instances based on skill type
            let instanceCount: Int
            if skill.name?.uppercased().contains("STUNT") == true || skill.name?.uppercased().contains("TOSS") == true {
                // Stunt/toss skills count stunt groups
                instanceCount = skill.stuntGroups?.count ?? 0
            } else {
                // Individual skills count athletes
                instanceCount = skill.athletes?.count ?? 0
            }
            
            switch skill.difficulty {
            case "Level Appropriate":
                current.levelAppropriate += instanceCount
            case "Advanced Level Appropriate":
                current.advanced += instanceCount
            case "Elite Level Appropriate":
                current.elite += instanceCount
            default:
                current.levelAppropriate += instanceCount
            }
            
            categoryCounts[categoryName] = current
        }
        
        return categoryCounts.map { category, counts in
            CategorySkillCount(
                categoryName: category,
                levelAppropriate: counts.levelAppropriate,
                advanced: counts.advanced,
                elite: counts.elite
            )
        }.sorted { $0.categoryName < $1.categoryName }
    }
    
    /// Count skills by category and difficulty for a team's routine
    func getSkillCountsForTeam(_ team: NSManagedObject) -> [CategorySkillCount] {
        guard let routine = team.value(forKey: "routine") as? Routine else { return [] }
        return countSkills(for: routine)
    }
}
