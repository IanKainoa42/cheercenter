import CoreData
import Foundation

extension Skill {
    /// Determines the difficulty category type based on skill attributes
    var derivedCategoryType: RoutineDifficultyCategoryType? {
        let categoryName = self.category?.name ?? ""
        let skillName = self.name ?? ""
        let sectionName = self.sectionName ?? ""

        // Jumps often appear under Standing Tumbling but should be categorized as Jumps
        if skillName.localizedCaseInsensitiveContains("Jump") {
            return .jumps
        }

        if categoryName.contains("Stunts") { return .stunts }

        // Match Engine Logic: Pyramids identified by section name
        if sectionName.localizedCaseInsensitiveContains("Pyramid") { return .pyramid }
        if categoryName.contains("Pyramid") { return .pyramid }

        if categoryName.contains("Tosses") { return .tosses }
        if categoryName.contains("Standing Tumbling") { return .standingTumbling }
        if categoryName.contains("Running Tumbling") { return .runningTumbling }

        // Fallback for exact matches if simple contains didn't catch it (though unlikely)
        return RoutineDifficultyCategoryType.allCases.first { type in
            categoryName == type.displayName
        }
    }

    /// Calculates participation count based on category type (Groups vs Athletes)
    func participationCount(for categoryType: RoutineDifficultyCategoryType) -> Int {
        // Delegate to centralized rules
        let rule = ScoringParticipationRules.rule(for: categoryType)

        switch rule {
        case .groups:
            // Return the count of stunt groups assigned to this skill
            return self.stuntGroups?.count ?? 0
        case .athletes:
            // Return the count of individual athletes assigned to this skill
            return self.athletes?.count ?? 0
        }
    }
}
