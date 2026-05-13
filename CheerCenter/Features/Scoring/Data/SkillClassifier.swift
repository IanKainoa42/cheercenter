import CheerRulesKit
import Foundation

// MARK: - Skill Classification

/// Pure skill classification functions
public struct SkillClassifier: Sendable {
    // Stateless classifier now relying on tags
    init() {}

    // Legacy support (deprecated)
    init(
        standingTumbling: Set<String>, runningTumbling: Set<String>,
        stunts: Set<String>, tosses: Set<String>, jumpKeywords: [String]
    ) {}

    func isStandingTumblingSkill(_ tags: Set<SkillTag>) -> Bool {
        tags.contains(.standing) && tags.contains(.tumbling)
    }

    func isRunningTumblingSkill(_ tags: Set<SkillTag>) -> Bool {
        tags.contains(.running) && tags.contains(.tumbling)
    }

    func isStuntSkill(_ tags: Set<SkillTag>) -> Bool {
        tags.contains(.stunt)
    }

    func isTossSkill(_ tags: Set<SkillTag>) -> Bool {
        tags.contains(.toss)
    }

    func isJumpSkill(_ tags: Set<SkillTag>) -> Bool {
        tags.contains(.jump)
    }

    // Keep string-based methods for backward capability if needed, but implementation should ideally rely on generating tags on the fly if strictly necessary,
    // or we assume callers will switch to tags.
    // For now, I'll keep the string methods but use TaggingService internally to bridge!

    func isStandingTumblingSkill(_ skillName: String) -> Bool {
        // Fallback: assumes standard naming if no tags provided
        // ideally we shouldn't use this anymore.
        // We can use TaggingService here!
        // But TaggingService needs category/difficulty to full work?
        // Actually TaggingService works best with full info.
        // If we only have name, it's guessed.
        let tags = TaggingService.generateTags(
            for: skillName, category: "", difficulty: "", level: 0)
        return isStandingTumblingSkill(tags)
    }

    func isRunningTumblingSkill(_ skillName: String) -> Bool {
        let tags = TaggingService.generateTags(
            for: skillName, category: "", difficulty: "", level: 0)
        return isRunningTumblingSkill(tags)
    }

    func isStuntSkill(_ skillName: String) -> Bool {
        let tags = TaggingService.generateTags(
            for: skillName, category: "", difficulty: "", level: 0)  // NO HINT
        return isStuntSkill(tags)
    }

    func isTossSkill(_ skillName: String) -> Bool {
        let tags = TaggingService.generateTags(
            for: skillName, category: "", difficulty: "", level: 0)  // NO HINT
        return isTossSkill(tags)
    }

    func isJumpSkill(_ skillName: String) -> Bool {
        let tags = TaggingService.generateTags(
            for: skillName, category: "", difficulty: "", level: 0)  // NO HINT
        return isJumpSkill(tags)
    }

    func isPyramidSection(_ sectionName: String?) -> Bool {
        guard let sectionName = sectionName else { return false }
        return sectionName.localizedCaseInsensitiveContains("pyramid")
    }
}
