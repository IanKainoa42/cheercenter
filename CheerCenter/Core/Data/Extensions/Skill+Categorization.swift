import CheerRulesKit
import Foundation

extension Skill {
    /// Determines the difficulty category type based on skill attributes
    var derivedCategoryType: RoutineDifficultyCategoryType? {
        let categoryName = self.category?.name ?? ""
        let skillName = self.name ?? ""
        let sectionName = self.sectionName ?? ""

        // Constants for category matching
        let stuntsKey = "Stunts"
        let pyramidKey = "Pyramid"
        let tossesKey = "Tosses"
        let standingTumblingKey = "Standing Tumbling"
        let runningTumblingKey = "Running Tumbling"
        let jumpKey = "Jump"

        // Check for Stunts, Pyramids, and Tosses first to avoid false positives
        if categoryName.localizedCaseInsensitiveContains(stuntsKey) { return .stunts }

        // Match Engine Logic: Pyramids identified by section name or category name
        if sectionName.localizedCaseInsensitiveContains(pyramidKey) { return .pyramid }
        if categoryName.localizedCaseInsensitiveContains(pyramidKey) { return .pyramid }

        if categoryName.localizedCaseInsensitiveContains(tossesKey) { return .tosses }

        // Jumps often appear under Standing Tumbling but should be categorized as Jumps
        // Checked AFTER stunts/pyramids/tosses to avoid "Jump to Stunt" issues
        if skillName.localizedCaseInsensitiveContains(jumpKey) {
            return .jumps
        }

        if categoryName.localizedCaseInsensitiveContains(standingTumblingKey) {
            return .standingTumbling
        }
        if categoryName.localizedCaseInsensitiveContains(runningTumblingKey) {
            return .runningTumbling
        }

        return nil
    }

    /// Calculates participation count based on category type (Groups vs Athletes)
    func participationCount(for categoryType: RoutineDifficultyCategoryType) -> Int {
        // Delegate to centralized rules
        // Inline the participation rule logic to avoid CheerRulesKit.SkillCategory name collision
        let rule: ScoringParticipationRule
        switch categoryType {
        case .stunts, .tosses, .pyramid:
            rule = .groups
        case .standingTumbling, .runningTumbling, .jumps:
            rule = .athletes
        }

        switch rule {
        case .groups:
            // Return the count of stunt groups assigned to this skill
            return self.stuntGroups?.count ?? 0
        case .athletes:
            // Return the count of individual athletes assigned to this skill
            return self.athletes?.count ?? 0
        }
    }

    /// Check if a skill is a stunt/toss skill using derived category and heuristics
    var isStuntOrToss: Bool {
        if let name = self.name, OfficialSkillsData.shared.isJumpSkillName(name) {

            if !name.localizedCaseInsensitiveContains("toss") && !name.localizedCaseInsensitiveContains("stunt") && !name.localizedCaseInsensitiveContains("throw") {
                return false
            }
        }

        let category = self.derivedCategoryType
        return category == .stunts || category == .tosses || category == .pyramid || OfficialSkillsData.shared.isStuntSkillName(self.name ?? "") || OfficialSkillsData.shared.isTossSkillName(self.name ?? "")
    }
}
