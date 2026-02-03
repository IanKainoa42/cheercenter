import Foundation

// Mocking necessary parts for the script to run standalone
struct OfficialSkill: Identifiable, Codable, Hashable {
    let id: String
    let name: String
    let difficulty: String
    let isSequence: Bool
    let sequenceSkills: String?
    let category: String
    let level: Int

    init(
        name: String, difficulty: String, isSequence: Bool, sequenceSkills: String?,
        category: String, level: Int
    ) {
        self.id = UUID().uuidString
        self.name = name
        self.difficulty = difficulty
        self.isSequence = isSequence
        self.sequenceSkills = sequenceSkills
        self.category = category
        self.level = level
    }
}

// Simplified MarkdownParser for testing
struct MarkdownParser {
    static func mapCategory(section: String?, subcategory: String?) -> String? {
        guard let section = section?.uppercased() else { return nil }
        switch section {
        case "STUNTS":
            switch (subcategory ?? "").uppercased() {
            case "INVERSION STYLE": return "Stunts - Inversion Style"
            case "RELEASE STYLE": return "Stunts - Release Style"
            case "TWISTING": return "Stunts - Twisting"
            case "COMBINATION/OTHER SKILLS": return "Stunts - Combinations/Other"
            case "COED STYLE": return "Stunts - Combinations/Other"
            case "DISMOUNT": return "Stunts - Dismount"
            default: return "Stunts - Combinations/Other"
            }
        case "TOSSES": return "Tosses"
        case "STANDING TUMBLING": return "Standing Tumbling"
        case "RUNNING TUMBLING": return "Running Tumbling"
        case "PYRAMID": return "Pyramid"
        default: return nil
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

    static func parseSkills(from contents: String, level: Int) -> [OfficialSkill] {
        var skills: [OfficialSkill] = []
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
                let skillName = String(line.dropFirst(2)).trimmingCharacters(
                    in: .whitespacesAndNewlines)
                guard !skillName.isEmpty else { return }
                let category =
                    mapCategory(section: currentSection, subcategory: currentSubcategory)
                    ?? "Unknown"
                let difficulty = currentDifficulty ?? "Level Appropriate"

                let skill = OfficialSkill(
                    name: skillName,
                    difficulty: difficulty,
                    isSequence: false,
                    sequenceSkills: nil,
                    category: category,
                    level: level
                )
                skills.append(skill)
            }
        }
        return skills
    }
}

// Function to process a file and print Swift code
func processFile(
    level: Int, filename: String, isLevel6Junior: Bool = false, isLevel6Worlds: Bool = false
) {
    let filePath =
        "/Users/ianrichardson/Projects/CheerCenter/CheerCenter/Resources/OfficialScoring/\(filename).md"
    do {
        let content = try String(contentsOfFile: filePath, encoding: .utf8)
        let skills = MarkdownParser.parseSkills(from: content, level: level)

        var varName = "level\(level)SkillsFallback"
        if isLevel6Junior { varName = "level6JuniorSkillsFallback" }
        if isLevel6Worlds { varName = "level6WorldsSkillsFallback" }

        print("// MARK: - Level \(level) (\(filename))")
        print("extension OfficialSkillsData {")
        print("    static let \(varName): [OfficialSkill] = [")
        for skill in skills {
            print("        OfficialSkill(")
            print("            name: \"\(skill.name)\",")
            print("            difficulty: \"\(skill.difficulty)\",")
            print("            isSequence: \(skill.isSequence),")
            print("            sequenceSkills: nil,")
            print("            category: \"\(skill.category)\",")
            print("            level: \(skill.level)")
            print("        ),")
        }
        print("    ]")
        print("}")
        print("")
    } catch {
        print("// Error reading file \(filename): \(error)")
    }
}

// Process Levels 1-4
for level in 1...4 {
    processFile(level: level, filename: "Level\(level)Skills")
}

// Level 5 is already done, but we can re-generate it or skip it. Let's skip it to save output size if we want,
// but the user asked for ALL levels. I'll include it for completeness if I was generating a single file,
// but I'll generate separate files. For this script, I'll just do 1-4 and 6.
// processFile(level: 5, filename: "Level5Skills")

// Process Level 6
processFile(level: 6, filename: "Level6JuniorSkills", isLevel6Junior: true)
processFile(level: 6, filename: "Level6WorldsSkills", isLevel6Worlds: true)
