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
            case "INVERSION STYLE": return "Stunts - Inversion Style"
            case "RELEASE STYLE": return "Stunts - Release Style"
            case "TWISTING": return "Stunts - Twisting"
            case "COMBINATION/OTHER SKILLS": return "Stunts - Combination/Other"
            case "COED STYLE": return "Stunts - Combination/Other"
            case "DISMOUNT": return "Stunts - Dismount"
            default: return "Stunts - Combination/Other"
            }
        case SkillSection.tosses.rawValue:
            return "Tosses"
        case SkillSection.standingTumbling.rawValue:
            return "Standing Tumbling"
        case SkillSection.runningTumbling.rawValue:
            return "Running Tumbling"
        case SkillSection.pyramid.rawValue:
            return "Pyramid"
        default:
            return nil
        }
    }
    
    static func mapDifficulty(_ header: String?) -> String? {
        guard let header = header?.uppercased() else { return nil }
        switch header {
        case "LEVEL SKILLS": return "Level Appropriate"
        case "ADVANCED SKILLS": return "Advanced Level Appropriate"
        case "ELITE SKILLS": return "Elite Level Appropriate"
        default: return nil
        }
    }
    
    static func loadSkillsFromMarkdown(file name: String, level: Int) -> [OfficialSkill] {
        // Try to find the file in a folder reference named "OfficialScoring copy"
        var contents: String?
        if let url = Bundle.main.url(forResource: name, withExtension: "md", subdirectory: "OfficialScoring copy"),
           let text = try? String(contentsOf: url, encoding: .utf8) {
            contents = text
        }
        // Fallback: try without subdirectory if the folder isn't a folder reference
        if contents == nil, let url = Bundle.main.url(forResource: name, withExtension: "md") {
            contents = try? String(contentsOf: url, encoding: .utf8)
        }
        // Fallback: search all markdown resources in bundle
        if contents == nil, let urls = Bundle.main.urls(forResourcesWithExtension: "md", subdirectory: nil) {
            for url in urls {
                if url.lastPathComponent == "\(name).md" {
                    contents = try? String(contentsOf: url, encoding: .utf8)
                    break
                }
            }
        }
        
        guard let contents = contents else {
            print("Could not find or load \(name).md")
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
                currentSubcategory = String(line.dropFirst(4))
                return
            }
            
            if line.hasPrefix("#### ") {
                currentDifficulty = mapDifficulty(String(line.dropFirst(5)))
                return
            }
            
            if line.hasPrefix("- ") {
                let skillName = String(line.dropFirst(2)).trimmingCharacters(in: .whitespacesAndNewlines)
                guard !skillName.isEmpty else { return }
                let category = mapCategory(section: currentSection, subcategory: currentSubcategory) ?? "Unknown"
                let difficulty = currentDifficulty ?? "Level Appropriate"
                
                let skill = OfficialSkill(
                    name: skillName,
                    difficulty: difficulty,
                    isSequence: false,
                    sequenceSkills: nil as String?,
                    category: category,
                    level: level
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
