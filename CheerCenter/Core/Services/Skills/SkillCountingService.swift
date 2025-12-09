import CoreData

/// Service for counting skills across categories and difficulty levels
class SkillCountingService: ObservableObject {
    static let shared = SkillCountingService()

    private init() {}

    /// Count skills by category and difficulty for a routine
    func countSkills(for routine: Routine) -> [CategorySkillCount] {
        guard let skills = routine.skills as? Set<Skill> else { return [] }

        var categoryCounts: [String: (levelAppropriate: Int, advanced: Int, elite: Int)] = [:]

        for skill in skills {
            // Use derived category type for robust identification
            let categoryType = skill.derivedCategoryType

            // Use the centralized participation count logic if possible, otherwise fallback
            let instanceCount: Int
            if let type = categoryType {
                instanceCount = skill.participationCount(for: type)
            } else {
                // Fallback: If stunt groups exist, count them; otherwise count athletes
                let groupCount = skill.stuntGroups?.count ?? 0
                if groupCount > 0 {
                    instanceCount = groupCount
                } else {
                    instanceCount = skill.athletes?.count ?? 0
                }
            }

            // Determine display name for the category
            let categoryName: String = {
                if let name = skill.category?.name, !name.isEmpty {
                    return name
                }
                return skill.sectionName ?? "Unassigned"
            }()

            var current = categoryCounts[categoryName] ?? (0, 0, 0)

            // Normalize difficulty string for matching
            let difficulty = skill.difficulty?.lowercased() ?? ""

            if difficulty.contains("elite") {
                current.elite += instanceCount
            } else if difficulty.contains("advanced") {
                current.advanced += instanceCount
            } else {
                // Default to Level Appropriate if not explicitly Advanced or Elite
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
    func getSkillCountsForTeam(_ team: Team) -> [CategorySkillCount] {
        guard let routine = team.routine else { return [] }
        return countSkills(for: routine)
    }
}
