import Foundation

// MARK: - Markdown Parsing Helpers

enum SkillSection: String {
    case stunts = "STUNTS"
    case tosses = "TOSSES"
    case standingTumbling = "STANDING TUMBLING"
    case runningTumbling = "RUNNING TUMBLING"
    case pyramid = "PYRAMID"
}

struct MarkdownParser {
    static func mapCategory(section: String?, subcategory: String?) -> String? {
        guard let section = section?.uppercased() else { return nil }
        switch section {
        case SkillSection.stunts.rawValue:
            switch (subcategory ?? "").uppercased() {
            case "INVERSION STYLE": return SkillConstants.Category.stuntsInversion
            case "RELEASE STYLE": return SkillConstants.Category.stuntsRelease
            case "TWISTING": return SkillConstants.Category.stuntsTwisting
            case "COMBINATION/OTHER SKILLS": return SkillConstants.Category.stuntsCombination
            case "COED STYLE": return SkillConstants.Category.stuntsCombination
            case "DISMOUNT": return SkillConstants.Category.stuntsDismount
            default: return SkillConstants.Category.stuntsCombination
            }
        case SkillSection.tosses.rawValue:
            return SkillConstants.Category.tosses
        case SkillSection.standingTumbling.rawValue:
            return SkillConstants.Category.standingTumbling
        case SkillSection.runningTumbling.rawValue:
            return SkillConstants.Category.runningTumbling
        case SkillSection.pyramid.rawValue:
            return SkillConstants.Category.pyramid
        default:
            return nil
        }
    }

    static func mapDifficulty(_ header: String?) -> String? {
        guard let header = header?.uppercased() else { return nil }
        switch header {
        case "LEVEL SKILLS": return SkillConstants.Difficulty.levelAppropriate
        case "ADVANCED SKILLS": return SkillConstants.Difficulty.advanced
        case "ELITE SKILLS": return SkillConstants.Difficulty.elite
        default: return nil
        }
    }

    static func mapScoringCategory(section: String?) -> RoutineDifficultyCategoryType? {
        guard let section = section?.uppercased() else { return nil }
        switch section {
        case SkillSection.stunts.rawValue: return .stunts
        case SkillSection.tosses.rawValue: return .tosses
        case SkillSection.standingTumbling.rawValue: return .standingTumbling
        case SkillSection.runningTumbling.rawValue: return .runningTumbling
        case SkillSection.pyramid.rawValue: return .pyramid
        default: return nil
        }
    }

    static func loadSkillsFromMarkdown(file name: String, level: Int) -> [OfficialSkill] {
        // Try to find the file in OfficialScoring folder reference
        var contents: String?
        if let url = Bundle.main.url(
            forResource: name, withExtension: "md", subdirectory: "OfficialScoring"),
            let text = try? String(contentsOf: url, encoding: .utf8) {
            contents = text
        }
        // Fallback: try without subdirectory if the folder isn't a folder reference
        if contents == nil, let url = Bundle.main.url(forResource: name, withExtension: "md") {
            contents = try? String(contentsOf: url, encoding: .utf8)
        }
        // Fallback: search all markdown resources in bundle
        if contents == nil,
            let urls = Bundle.main.urls(forResourcesWithExtension: "md", subdirectory: nil) {
            for url in urls {
                if url.lastPathComponent == "\(name).md" {
                    contents = try? String(contentsOf: url, encoding: .utf8)
                    break
                }
            }
        }

        guard let contents = contents else {
            AppLogger.error("Error parsing markdown: \(name).md", category: .ui)
            return []
        }

        return parseSkills(from: contents, level: level)
    }
}

extension MarkdownParser {
    /// Parses markdown text into official skills. Used internally and in unit tests to validate
    /// new sections (e.g., Pyramid) without needing bundle files.
    static func parseSkills(from contents: String, level: Int) -> [OfficialSkill] {
        var skills: [OfficialSkill] = []
        var seenIds = Set<String>()
        var currentSection: String?
        var currentSubcategory: String?
        var currentDifficulty: String?

        contents.enumerateLines { raw, _ in
            let line = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !line.isEmpty else { return }

            if line.hasPrefix("## ") {
                currentSection = String(line.dropFirst(3))
                currentSubcategory = nil
                currentDifficulty = nil
                return
            }

            if line.hasPrefix("### ") {
                let text = String(line.dropFirst(4))
                // Check if this Level 3 header is actually a difficulty header (e.g. in Standing Tumbling)
                if let difficulty = mapDifficulty(text) {
                    currentDifficulty = difficulty
                    // We don't treat it as a subcategory if it's a difficulty
                } else {
                    currentSubcategory = text
                    // Reset difficulty when entering a new subcategory
                    currentDifficulty = nil
                }
                return
            }

            if line.hasPrefix("#### ") {
                currentDifficulty = mapDifficulty(String(line.dropFirst(5)))
                return
            }

            if line.hasPrefix("- ") {
                let skillName = String(line.dropFirst(2)).trimmingCharacters(
                    in: .whitespacesAndNewlines)
                guard !skillName.isEmpty else { return }
                let category =
                    mapCategory(section: currentSection, subcategory: currentSubcategory)
                    ?? "Unknown"
                let difficulty = currentDifficulty ?? "Level Appropriate"

                // Generate semantically rich tags for this skill
                let tags = TaggingService.generateTags(
                    for: skillName,
                    category: category,
                    difficulty: difficulty,
                    level: level
                )

                let scoringCategory = mapScoringCategory(section: currentSection)

                let skill = OfficialSkill(
                    name: skillName,
                    difficulty: difficulty,
                    isSequence: false,
                    sequenceSkills: nil as String?,
                    category: category,
                    level: level,
                    tags: tags,  // Pass generated tags
                    scoringCategory: scoringCategory
                )

                // Only add if we haven't seen this ID before (deduplication)
                if !seenIds.contains(skill.id) {
                    seenIds.insert(skill.id)
                    skills.append(skill)
                }
            }
        }

        return skills
    }
}
