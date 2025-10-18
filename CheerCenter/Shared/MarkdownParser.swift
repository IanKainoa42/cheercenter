import Foundation

// MARK: - Markdown Parsing Helpers

enum SkillSection: String {
    case stunts = "STUNTS"
    case tosses = "TOSSES"
    case standingTumbling = "STANDING TUMBLING"
    case runningTumbling = "RUNNING TUMBLING"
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
        
        var skills: [OfficialSkill] = []
        var currentSection: String?
        var currentSubcategory: String?
        var currentDifficulty: String?
        
        contents.enumerateLines { raw, _ in
            let line = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            
            // Skip empty lines
            if line.isEmpty { return }
            
            // Check for section headers (##)
            if line.hasPrefix("## ") {
                currentSection = String(line.dropFirst(3))
                currentSubcategory = nil
                return
            }
            
            // Check for subcategory headers (###)
            if line.hasPrefix("### ") {
                currentSubcategory = String(line.dropFirst(4))
                return
            }
            
            // Check for difficulty headers (####)
            if line.hasPrefix("#### ") {
                currentDifficulty = mapDifficulty(String(line.dropFirst(5)))
                return
            }
            
            // Check for skill lines (starting with -)
            if line.hasPrefix("- ") {
                let skillName = String(line.dropFirst(2)).trimmingCharacters(in: .whitespacesAndNewlines)
                if !skillName.isEmpty {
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
                    skills.append(skill)
                }
            }
        }
        
        return skills
    }
}
