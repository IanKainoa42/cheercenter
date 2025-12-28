import Foundation
import SwiftUI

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

    static func loadSkillsFromMarkdown(file name: String, level: Int) -> [OfficialSkill] {
        // Try to find the file in OfficialScoring folder reference
        var contents: String?
        if let url = Bundle.main.url(
            forResource: name, withExtension: "md", subdirectory: "OfficialScoring"),
            let text = try? String(contentsOf: url, encoding: .utf8)
        {
            contents = text
        }
        // Fallback: try without subdirectory if the folder isn't a folder reference
        if contents == nil, let url = Bundle.main.url(forResource: name, withExtension: "md") {
            contents = try? String(contentsOf: url, encoding: .utf8)
        }
        // Fallback: search all markdown resources in bundle
        if contents == nil,
            let urls = Bundle.main.urls(forResourcesWithExtension: "md", subdirectory: nil)
        {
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

                let skill = OfficialSkill(
                    name: skillName,
                    difficulty: difficulty,
                    isSequence: false,
                    sequenceSkills: nil as String?,
                    category: category,
                    level: level,
                    tags: tags  // Pass generated tags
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

// MARK: - Tagging Service

/// Service responsible for analyzing skill data and generating semantic tags
public struct TaggingService {

    /// Generates a set of tags for a given skill based on its metadata
    /// - Parameters:
    ///   - name: The raw name of the skill
    ///   - category: The category string (e.g. "Stunts", "Running Tumbling")
    ///   - difficulty: The difficulty classification (e.g. "Elite", "Advanced")
    ///   - level: The numeric level (1-7)
    /// - Returns: A set of semantically relevant SkillTag objects
    public static func generateTags(
        for name: String, category: String, difficulty: String, level: Int
    ) -> Set<SkillTag> {
        var tags = Set<SkillTag>()
        let lowerName = name.lowercased()
        let lowerCategory = category.lowercased()

        // 1. Basic Level & Difficulty
        tags.insert(.level(level))

        if !difficulty.isEmpty {
            // Clean up difficulty string if needed
            let cleanDifficulty: String
            if difficulty.localizedCaseInsensitiveContains("Elite") {
                cleanDifficulty = "Elite"
            } else if difficulty.localizedCaseInsensitiveContains("Advanced") {
                cleanDifficulty = "Advanced"
            } else {
                cleanDifficulty = "Level Appropriate"
            }
            tags.insert(.difficulty(cleanDifficulty))
        }

        // 2. Structural Category
        if lowerCategory.contains("stunt") {
            tags.insert(.stunt)
        } else if lowerCategory.contains("pyramid") {
            tags.insert(.pyramid)
        } else if lowerCategory.contains("toss") {
            tags.insert(.toss)
        } else if lowerCategory.contains("jump") {
            tags.insert(.jump)
        } else if lowerCategory.contains("tumbling") {
            tags.insert(.tumbling)
            if lowerCategory.contains("standing") {
                tags.insert(.standing)
            } else if lowerCategory.contains("running") {
                tags.insert(.running)
            }
        }

        // 3. Attribute Extraction

        // Helper to check words
        func has(_ word: String) -> Bool {
            return lowerName.contains(word)
        }

        // Heights
        if has("ground level") || has("ground") { tags.insert(.groundLevel) }
        if has("waist level") { tags.insert(.waistLevel) }
        if has("prep level") || has("prep") { tags.insert(.prepLevel) }
        if has("extended") || has("extension") { tags.insert(.extendedLevel) }

        // Attributes
        if has("bracer") || has("assisted") { tags.insert(.assisted) }
        if has("inversion") || has("inverted") || has("handstand") { tags.insert(.inversion) }
        if has("release") || has("switch up") || has("tic toc") { tags.insert(.release) }
        if has("dismount") || has("cradle") || has("pop off") { tags.insert(.dismount) }
        if has("coed") { tags.insert(.coed) }

        // Specific Types
        if has("tic toc") { tags.insert(.ticToc) }
        if has("switch up") { tags.insert(.switchUp) }
        if has("lib") { tags.insert(.lib) }
        if has("body position") || has("arabesque") || has("scale") || has("heel stretch")
            || has("bow and arrow")
        {
            tags.insert(.bodyPosition)
        }

        // Rotations / Twists
        if has("1/4") || has("quarter") || has("1/4 twist") { tags.insert(.twist(0.25)) }
        if has("1/2") || has("half") || has("1/2 twist") { tags.insert(.twist(0.5)) }
        // "Full" is tricky because "Full up" is a twist, "Full" tumbling is rotation. Context matters.
        if lowerCategory.contains("stunt") || lowerCategory.contains("toss") {
            if has("full") || has("360") { tags.insert(.twist(1.0)) }
            if has("double") { tags.insert(.twist(2.0)) }
        } else if lowerCategory.contains("tumbling") {
            // Tumbling twists logic could be added here
        }

        return tags
    }
}
