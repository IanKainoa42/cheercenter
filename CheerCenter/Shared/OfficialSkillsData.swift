import Foundation

public struct OfficialSkill: Identifiable, Sendable {
    public let id: String
    let name: String
    let difficulty: String
    let isSequence: Bool
    let sequenceSkills: String?
    let category: String
    let level: Int
    
    init(name: String, difficulty: String, isSequence: Bool, sequenceSkills: String?, category: String, level: Int) {
        self.id = "\(level)-\(name)" // Create unique ID combining level and name
        self.name = name
        self.difficulty = difficulty
        self.isSequence = isSequence
        self.sequenceSkills = sequenceSkills
        self.category = category
        self.level = level
    }
}

public class OfficialSkillsData {
    static let shared = OfficialSkillsData()

    private var allCachedSkills: [OfficialSkill]?
    private var isLoading = false
    private var loadingCompletionHandlers: [(Bool) -> Void] = []
    private var levelCache: [Int: [OfficialSkill]] = [:]

    private init() {
        // Don't load skills on init - use lazy loading instead
    }

    // MARK: - Markdown Parsing Helpers
    private enum SkillSection: String { case stunts = "STUNTS", tosses = "TOSSES", standingTumbling = "STANDING TUMBLING", runningTumbling = "RUNNING TUMBLING" }

    private func mapCategory(section: String?, subcategory: String?) -> String? {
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

    private func mapDifficulty(_ header: String?) -> String? {
        guard let header = header?.uppercased() else { return nil }
        switch header {
        case "LEVEL SKILLS": return "Level Appropriate"
        case "ADVANCED SKILLS": return "Advanced Level Appropriate"
        case "ELITE SKILLS": return "Elite Level Appropriate"
        default: return nil
        }
    }

    private func loadSkillsFromMarkdown(file name: String, level: Int) -> [OfficialSkill] {
        // Try to find the file in a folder reference named "OfficialScoring copy"
        var contents: String? = nil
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
            let lowercaseName = name.lowercased()
            if let match = urls.first(where: { (url: URL) in
                let component = url.lastPathComponent.lowercased()
                return component == "\(lowercaseName).md"
            }) {
                contents = try? String(contentsOf: match, encoding: .utf8)
            }
        }
        guard let contents = contents else { return [] }

        var currentSection: String? = nil
        var currentSubcategory: String? = nil
        var currentDifficulty: String? = nil
        var results: [OfficialSkill] = []

        contents.enumerateLines { raw, _ in
            let line = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            if line.hasPrefix("#### ") {
                currentDifficulty = self.mapDifficulty(String(line.dropFirst(5)))
                return
            }
            if line.hasPrefix("### ") {
                currentSubcategory = String(line.dropFirst(4))
                return
            }
            if line.hasPrefix("## ") {
                currentSection = String(line.dropFirst(3)).uppercased()
                currentSubcategory = nil
                currentDifficulty = nil
                return
            }
            if line.hasPrefix("# ") || line.isEmpty { return }
            if line.hasPrefix("- ") {
                let name = String(line.dropFirst(2))
                guard let category = self.mapCategory(section: currentSection, subcategory: currentSubcategory) else { return }
                let difficulty = currentDifficulty ?? "Level Appropriate"
                results.append(OfficialSkill(name: name, difficulty: difficulty, isSequence: false, sequenceSkills: nil, category: category, level: level))
            }
        }
        
        // Deduplicate skills by ID to prevent SwiftUI ForEach warnings
        var seen: Set<String> = []
        var deduplicatedResults: [OfficialSkill] = []
        for skill in results {
            if !seen.contains(skill.id) {
                seen.insert(skill.id)
                deduplicatedResults.append(skill)
            }
        }
        
        return deduplicatedResults
    }

    private func mergeUnique(_ a: [OfficialSkill], _ b: [OfficialSkill]) -> [OfficialSkill] {
        var seen: Set<String> = []
        var out: [OfficialSkill] = []
        for s in a + b {
            let key = "\(s.name)|\(s.difficulty)|\(s.category)"
            if seen.contains(key) { continue }
            seen.insert(key)
            out.append(s)
        }
        return out
    }
    
    private func loadAllSkillsAsync() {
        guard !isLoading else { return }
        isLoading = true

        // Use lower priority to avoid blocking UI interactions
        DispatchQueue.global(qos: .utility).async { [weak self] in
            guard let self = self else { return }

            let allSkills = self.loadAllSkills()

            DispatchQueue.main.async {
                self.allCachedSkills = allSkills
                self.isLoading = false

                // Notify any waiting completion handlers
                for handler in self.loadingCompletionHandlers {
                    handler(true)
                }
                self.loadingCompletionHandlers.removeAll()
            }
        }
    }

    private func loadAllSkills() -> [OfficialSkill] {
        var allSkills: [OfficialSkill] = []
        for level in 1...7 {
            allSkills.append(contentsOf: loadSkillsForLevel(level))
        }
        return allSkills
    }

    public func getAllSkills(completion: @escaping ([OfficialSkill]) -> Void) {
        if let cached = allCachedSkills {
            completion(cached)
        } else if isLoading {
            // Wait for loading to complete
            loadingCompletionHandlers.append { _ in
                if let cached = self.allCachedSkills {
                    completion(cached)
                } else {
                    completion([])
                }
            }
        } else {
            // Start lazy loading
            loadAllSkillsAsync()
            loadingCompletionHandlers.append { _ in
                if let cached = self.allCachedSkills {
                    completion(cached)
                } else {
                    completion([])
                }
            }
        }
    }
    
    /// Async/await version of getAllSkills
    public func getAllSkills() async -> [OfficialSkill] {
        return await withCheckedContinuation { continuation in
            getAllSkills { skills in
                continuation.resume(returning: skills)
            }
        }
    }

    public func getAllSkillsSync() -> [OfficialSkill] {
        if let cached = allCachedSkills {
            return cached
        } else {
            // Start lazy loading and return empty array for now
            // The caller should use the async version for better performance
            loadAllSkillsAsync()
            return []
        }
    }
    
    private func loadSkillsForLevel(_ level: Int) -> [OfficialSkill] {
        switch level {
        case 1:
            return getLevel1Skills()
        case 2:
            return getLevel2Skills()
        case 3:
            return getLevel3Skills()
        case 4:
            return getLevel4Skills()
        case 5:
            return getLevel5Skills()
        case 6:
            return getLevel6Skills()
        case 7:
            return getLevel7Skills()
        default:
            return []
        }
    }

    public func getSkillsForLevel(_ level: Int) -> [OfficialSkill] {
        // Check level cache first
        if let cachedLevelSkills = levelCache[level] {
            return cachedLevelSkills
        }
        
        // If all skills are cached, filter from there
        if let cached = allCachedSkills {
            let levelSkills = cached.filter { $0.level == level }
            levelCache[level] = levelSkills
            return levelSkills
        }
        
        // Load only this level's skills lazily
        let levelSkills = loadSkillsForLevel(level)
        levelCache[level] = levelSkills
        return levelSkills
    }

    public func getSkillsForLevel(_ level: Int, completion: @escaping ([OfficialSkill]) -> Void) {
        // Check level cache first
        if let cachedLevelSkills = levelCache[level] {
            completion(cachedLevelSkills)
            return
        }
        
        // If all skills are cached, filter from there
        if let cached = allCachedSkills {
            let levelSkills = cached.filter { $0.level == level }
            levelCache[level] = levelSkills
            completion(levelSkills)
            return
        }
        
        // Load only this level's skills lazily on background thread
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else { return }
            let levelSkills = self.loadSkillsForLevel(level)
            
            DispatchQueue.main.async {
                self.levelCache[level] = levelSkills
                completion(levelSkills)
            }
        }
    }
    
    /// Find the level of a skill by matching name and difficulty
    func getSkillLevel(name: String, difficulty: String) -> Int? {
        let allSkills = getAllSkillsSync()
        return allSkills.first { skill in
            skill.name == name && skill.difficulty == difficulty
        }?.level
    }

    /// Get skills for the same level as the given skill
    public func getSkillsForSameLevel(as skill: OfficialSkill) -> [OfficialSkill] {
        return getSkillsForLevel(skill.level)
    }

    /// Find official skill by name and difficulty
    public func findOfficialSkill(name: String, difficulty: String) -> OfficialSkill? {
        let allSkills = getAllSkillsSync()
        return allSkills.first { skill in
            skill.name == name && skill.difficulty == difficulty
        }
    }

    /// Async version of getSkillLevel
    func getSkillLevel(name: String, difficulty: String, completion: @escaping (Int?) -> Void) {
        getAllSkills { allSkills in
            let level = allSkills.first { skill in
                skill.name == name && skill.difficulty == difficulty
            }?.level
            completion(level)
        }
    }

    /// Async version of findOfficialSkill
    public func findOfficialSkill(name: String, difficulty: String, completion: @escaping (OfficialSkill?) -> Void) {
        getAllSkills { allSkills in
            let skill = allSkills.first { skill in
                skill.name == name && skill.difficulty == difficulty
            }
            completion(skill)
        }
    }
    
    // MARK: - Skill Classification Helpers
    
    /// Check if a skill is a stunt skill based on its category
    public func isStuntSkill(_ skillName: String) -> Bool {
        let allSkills = getAllSkillsSync()
        return allSkills.contains { skill in
            skill.name == skillName && skill.category.hasPrefix("Stunts")
        }
    }
    
    /// Check if a skill is a toss skill based on its category
    public func isTossSkill(_ skillName: String) -> Bool {
        let allSkills = getAllSkillsSync()
        return allSkills.contains { skill in
            skill.name == skillName && skill.category == "Tosses"
        }
    }
    
    /// Check if a skill is a tumbling skill based on its category
    public func isTumblingSkill(_ skillName: String) -> Bool {
        let allSkills = getAllSkillsSync()
        return allSkills.contains { skill in
            skill.name == skillName && (skill.category == "Standing Tumbling" || skill.category == "Running Tumbling")
        }
    }
    
    /// Check if a skill is a running tumbling skill based on its category
    public func isRunningTumblingSkill(_ skillName: String) -> Bool {
        let allSkills = getAllSkillsSync()
        return allSkills.contains { skill in
            skill.name == skillName && skill.category == "Running Tumbling"
        }
    }
    
    /// Check if a skill is a jump skill based on keywords (since jumps aren't in official skills data)
    public func isJumpSkill(_ skillName: String) -> Bool {
        let jumpKeywords = ["JUMP", "TOE TOUCH", "PIKE", "HURDLER", "SWITCH", "FRONT", "SIDE", "DOUBLE", "TRIPLE"]
        let upperSkillName = skillName.uppercased()
        return jumpKeywords.contains { upperSkillName.contains($0) }
    }
    
    private func getLevel1Skills() -> [OfficialSkill] {
        return [
            // STUNTS - RELEASE STYLE
            OfficialSkill(name: "Release style from ground level (switch up) to lib below prep level", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Release Style", level: 1),
            OfficialSkill(name: "Tic toc below prep level (lib to lib)", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Release Style", level: 1),
            OfficialSkill(name: "Release style from ground level (switch up) to body position below prep level", difficulty: "Advanced Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Release Style", level: 1),
            OfficialSkill(name: "Tic toc below prep level (lib to body position)", difficulty: "Advanced Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Release Style", level: 1),
            OfficialSkill(name: "Tic toc at prep level (lib to body position) with bracer", difficulty: "Advanced Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Release Style", level: 1),
            OfficialSkill(name: "Release style from waist level to prep level lib with bracer", difficulty: "Advanced Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Release Style", level: 1),
            OfficialSkill(name: "Release style from ground level (switch up) to prep level lib with bracer", difficulty: "Advanced Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Release Style", level: 1),
            OfficialSkill(name: "Release style from ground level (switch up) to prep level body position with bracer", difficulty: "Elite Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Release Style", level: 1),
            OfficialSkill(name: "Tic toc below prep level (body position to body position)", difficulty: "Elite Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Release Style", level: 1),
            OfficialSkill(name: "Tic toc at prep level (body position to body position) with bracer", difficulty: "Elite Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Release Style", level: 1),
            OfficialSkill(name: "Release style from waist level to prep level body position with bracer", difficulty: "Elite Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Release Style", level: 1),
            
            // STUNTS - TWISTING
            OfficialSkill(name: "1/4 twisting transition to below prep level", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Twisting", level: 1),
            OfficialSkill(name: "1/4 twisting transition to ground level", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Twisting", level: 1),
            OfficialSkill(name: "1/4 twisting transition from prep level", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Twisting", level: 1),
            OfficialSkill(name: "1/4 twisting transition at prep level to prep stunt", difficulty: "Advanced Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Twisting", level: 1),
            OfficialSkill(name: "1/4 twisting transition from below prep to prep level lib with bracer", difficulty: "Advanced Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Twisting", level: 1),
            OfficialSkill(name: "1/4 twisting transition to prep stunt from below prep level", difficulty: "Elite Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Twisting", level: 1),
            OfficialSkill(name: "1/4 twisting transition from below prep level to prep level body position with bracer", difficulty: "Elite Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Twisting", level: 1),
            
            // STUNTS - COMBINATION/OTHER SKILLS
            OfficialSkill(name: "Back stand", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Combination/Other", level: 1),
            OfficialSkill(name: "Prep level show & go", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Combination/Other", level: 1),
            OfficialSkill(name: "Straddle sit", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Combination/Other", level: 1),
            OfficialSkill(name: "Flat back", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Combination/Other", level: 1),
            OfficialSkill(name: "Extended straddle sit", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Combination/Other", level: 1),
            OfficialSkill(name: "Below prep level 1 leg stunt", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Combination/Other", level: 1),
            OfficialSkill(name: "1/4 twisting tic toc at prep level (lib to lib) with bracer", difficulty: "Advanced Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Combination/Other", level: 1),
            OfficialSkill(name: "1/4 twisting tic toc below prep level (lib to body position)", difficulty: "Advanced Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Combination/Other", level: 1),
            OfficialSkill(name: "Transition from below prep level to prep level body position with bracer", difficulty: "Advanced Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Combination/Other", level: 1),
            OfficialSkill(name: "1/4 twisting tic toc at prep level (body position to body position) with bracer", difficulty: "Elite Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Combination/Other", level: 1),
            OfficialSkill(name: "1/4 twisting release from ground level (switch up) to prep level lib with bracer", difficulty: "Elite Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Combination/Other", level: 1),
            OfficialSkill(name: "1/4 twisting release from waist level to prep level lib with bracer", difficulty: "Elite Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Combination/Other", level: 1),
            OfficialSkill(name: "1/4 twisting tic toc below prep level (body position to body position)", difficulty: "Elite Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Combination/Other", level: 1),
            
            // STUNTS - DISMOUNT
            OfficialSkill(name: "Extended flat back", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Dismount", level: 1),
            OfficialSkill(name: "Prep level 1 leg stunt with bracer", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Dismount", level: 1),
            OfficialSkill(name: "Shoulder sit", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Dismount", level: 1),
            OfficialSkill(name: "Chair", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Dismount", level: 1),
            OfficialSkill(name: "Shoulder stand", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Dismount", level: 1),
            OfficialSkill(name: "Prone", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Dismount", level: 1),
            OfficialSkill(name: "Step down", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Dismount", level: 1),
            OfficialSkill(name: "Straight cradle from prep stunt", difficulty: "Elite Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Dismount", level: 1),
            
            // STANDING TUMBLING
            OfficialSkill(name: "FORWARD ROLL", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Standing Tumbling", level: 1),
            OfficialSkill(name: "STRADDLE ROLL", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Standing Tumbling", level: 1),
            OfficialSkill(name: "PUSHUP TO BACKBEND", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Standing Tumbling", level: 1),
            OfficialSkill(name: "BACKWARD ROLL", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Standing Tumbling", level: 1),
            OfficialSkill(name: "HANDSTAND", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Standing Tumbling", level: 1),
            OfficialSkill(name: "BACKBEND KICK OVER", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Standing Tumbling", level: 1),
            OfficialSkill(name: "STANDING BACKBEND", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Standing Tumbling", level: 1),
            OfficialSkill(name: "FRONT LIMBER / BACK LIMBER", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Standing Tumbling", level: 1),
            OfficialSkill(name: "BACK WALKOVER (BWO)", difficulty: "Advanced Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Standing Tumbling", level: 1),
            OfficialSkill(name: "BWO - BACKWARD ROLL - BWO", difficulty: "Advanced Level Appropriate", isSequence: true, sequenceSkills: "BWO + Backward Roll + BWO", category: "Standing Tumbling", level: 1),
            OfficialSkill(name: "BACK EXTENSION ROLL", difficulty: "Advanced Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Standing Tumbling", level: 1),
            OfficialSkill(name: "BWO SERIES", difficulty: "Elite Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Standing Tumbling", level: 1),
            OfficialSkill(name: "BWO SWITCH LEG", difficulty: "Elite Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Standing Tumbling", level: 1),
            OfficialSkill(name: "BACK EXTENSION ROLL - BWO/BWO SERIES", difficulty: "Elite Level Appropriate", isSequence: true, sequenceSkills: "Back Extension Roll + BWO/BWO Series", category: "Standing Tumbling", level: 1),
            OfficialSkill(name: "VALDEZ", difficulty: "Elite Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Standing Tumbling", level: 1),
            
            // RUNNING TUMBLING
            OfficialSkill(name: "CARTWHEEL (CW)", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Running Tumbling", level: 1),
            OfficialSkill(name: "CARTWHEEL - BACKWARD ROLL", difficulty: "Level Appropriate", isSequence: true, sequenceSkills: "Cartwheel + Backward Roll", category: "Running Tumbling", level: 1),
            OfficialSkill(name: "HANDSTAND - FORWARD ROLL", difficulty: "Level Appropriate", isSequence: true, sequenceSkills: "Handstand + Forward Roll", category: "Running Tumbling", level: 1),
            OfficialSkill(name: "CARTWHEEL - BWO/BWO SWITCH LEG", difficulty: "Advanced Level Appropriate", isSequence: true, sequenceSkills: "Cartwheel + BWO/BWO Switch Leg", category: "Running Tumbling", level: 1),
            OfficialSkill(name: "ROUND OFF (RO)", difficulty: "Advanced Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Running Tumbling", level: 1),
            OfficialSkill(name: "FRONT WALKOVER (FWO) / FWO SERIES", difficulty: "Advanced Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Running Tumbling", level: 1),
            OfficialSkill(name: "HANDSTAND - FORWARD ROLL - CARTWHEEL", difficulty: "Advanced Level Appropriate", isSequence: true, sequenceSkills: "Handstand + Forward Roll + Cartwheel", category: "Running Tumbling", level: 1),
            OfficialSkill(name: "CARTWHEEL - BWO SERIES", difficulty: "Elite Level Appropriate", isSequence: true, sequenceSkills: "Cartwheel + BWO Series", category: "Running Tumbling", level: 1),
            OfficialSkill(name: "FWO - CARTWHEEL / ROUND OFF", difficulty: "Elite Level Appropriate", isSequence: true, sequenceSkills: "FWO + Cartwheel/Round Off", category: "Running Tumbling", level: 1),
            OfficialSkill(name: "FWO - CW - BWO/BWO SERIES", difficulty: "Elite Level Appropriate", isSequence: true, sequenceSkills: "FWO + Cartwheel + BWO/BWO Series", category: "Running Tumbling", level: 1),
            OfficialSkill(name: "FWO - CW - BWO SWITCH LEG", difficulty: "Elite Level Appropriate", isSequence: true, sequenceSkills: "FWO + Cartwheel + BWO Switch Leg", category: "Running Tumbling", level: 1),
            OfficialSkill(name: "HANDSTAND - FORWARD ROLL - CARTWHEEL BWO/BWO SERIES", difficulty: "Elite Level Appropriate", isSequence: true, sequenceSkills: "Handstand + Forward Roll + Cartwheel + BWO/BWO Series", category: "Running Tumbling", level: 1),
            
            // JUMPS (Common cheer jumps not in official skills)
            OfficialSkill(name: "TOE TOUCH", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Jumps", level: 1),
            OfficialSkill(name: "PIKE JUMP", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Jumps", level: 1),
            OfficialSkill(name: "HURDLER", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Jumps", level: 1),
            OfficialSkill(name: "DOUBLE TOE TOUCH", difficulty: "Advanced Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Jumps", level: 1),
            OfficialSkill(name: "TRIPLE TOE TOUCH", difficulty: "Elite Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Jumps", level: 1),
            
            // PYRAMIDS (Common pyramid skills)
            OfficialSkill(name: "LIBERTY", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Pyramids", level: 1),
            OfficialSkill(name: "HEEL STRETCH", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Pyramids", level: 1),
            OfficialSkill(name: "SCORPION", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Pyramids", level: 1),
            OfficialSkill(name: "CUPIE", difficulty: "Advanced Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Pyramids", level: 1),
            OfficialSkill(name: "REWIND", difficulty: "Elite Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Pyramids", level: 1)
        ]
    }
    
    private func getLevel2Skills() -> [OfficialSkill] {
        return [
            // STUNTS - INVERSION STYLE
            OfficialSkill(name: "Inversion from ground level to below prep level", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Inversion Style", level: 2),
            OfficialSkill(name: "Inversion from ground level to prep level", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Inversion Style", level: 2),
            OfficialSkill(name: "Inversion from ground level to prep stunt", difficulty: "Advanced Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Inversion Style", level: 2),
            OfficialSkill(name: "Inversion from ground level to prep level 1 leg stunt", difficulty: "Advanced Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Inversion Style", level: 2),
            OfficialSkill(name: "Inversion from ground level to extension", difficulty: "Elite Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Inversion Style", level: 2),
            OfficialSkill(name: "Inversion from ground level to prep level body position", difficulty: "Elite Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Inversion Style", level: 2),
            
            // STUNTS - RELEASE STYLE
            OfficialSkill(name: "Tic toc at prep level (lib to lib)", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Release Style", level: 2),
            OfficialSkill(name: "Tic toc at prep level (lib to body position)", difficulty: "Advanced Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Release Style", level: 2),
            OfficialSkill(name: "Release style from ground level (switch up) to prep level lib", difficulty: "Advanced Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Release Style", level: 2),
            OfficialSkill(name: "Release style from waist level to prep level lib", difficulty: "Advanced Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Release Style", level: 2),
            OfficialSkill(name: "Tic toc at prep level (body position to body position)", difficulty: "Elite Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Release Style", level: 2),
            OfficialSkill(name: "Release style from ground level (switch up) to prep level body position", difficulty: "Elite Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Release Style", level: 2),
            OfficialSkill(name: "Release style from waist level to prep level body position", difficulty: "Elite Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Release Style", level: 2),
            
            // STUNTS - TWISTING
            OfficialSkill(name: "1/2 twisting transition to below prep level", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Twisting", level: 2),
            OfficialSkill(name: "1/2 twisting transition to prep level", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Twisting", level: 2),
            OfficialSkill(name: "1/4 twisting transition to prep level 1 leg stunt", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Twisting", level: 2),
            OfficialSkill(name: "1/4 twisting transition to extended stunt", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Twisting", level: 2),
            OfficialSkill(name: "1/2 twisting transition at prep level to prep level body position", difficulty: "Advanced Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Twisting", level: 2),
            OfficialSkill(name: "1/2 twisting transition to prep level 1 leg stunt", difficulty: "Advanced Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Twisting", level: 2),
            OfficialSkill(name: "1/2 twisting transition to extension", difficulty: "Elite Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Twisting", level: 2),
            OfficialSkill(name: "1/2 twisting transition to prep level body position", difficulty: "Elite Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Twisting", level: 2),
            
            // STUNTS - COMBINATION/OTHER SKILLS
            OfficialSkill(name: "Prep level 1 leg stunt", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Combination/Other", level: 2),
            OfficialSkill(name: "Extension", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Combination/Other", level: 2),
            OfficialSkill(name: "Barrel Roll", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Combination/Other", level: 2),
            OfficialSkill(name: "Leap frog variations", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Combination/Other", level: 2),
            OfficialSkill(name: "Walk in prep level press extension", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Combination/Other", level: 2),
            OfficialSkill(name: "1/2 twisting transition to prone", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Combination/Other", level: 2),
            OfficialSkill(name: "1/2 twisting tic toc to prep level 1 leg stunt", difficulty: "Advanced Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Combination/Other", level: 2),
            OfficialSkill(name: "1/2 twisting inversion from ground level to prep level 1 leg stunt", difficulty: "Advanced Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Combination/Other", level: 2),
            OfficialSkill(name: "1/2 twisting transition from extension to cradle position", difficulty: "Advanced Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Combination/Other", level: 2),
            OfficialSkill(name: "1/2 twisting inversion from ground level to extension", difficulty: "Elite Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Combination/Other", level: 2),
            OfficialSkill(name: "1/2 twisting inversion from ground level to prep level body position", difficulty: "Elite Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Combination/Other", level: 2),
            OfficialSkill(name: "1/2 twisting tic toc at prep level 1 leg stunt to body position", difficulty: "Elite Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Combination/Other", level: 2),
            
            // STUNTS - DISMOUNT
            OfficialSkill(name: "Straight cradle from prep level body position", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Dismount", level: 2),
            OfficialSkill(name: "Straight cradle from extension", difficulty: "Advanced Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Dismount", level: 2),
            OfficialSkill(name: "1/4 twisting dismount from prep stunt or extension to cradle", difficulty: "Elite Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Dismount", level: 2),
            
            // TOSSES
            OfficialSkill(name: "Straight ride toss", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Tosses", level: 2),
            
            // STANDING TUMBLING
            OfficialSkill(name: "BACK HANDSPRING (BHS)", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Standing Tumbling", level: 2),
            OfficialSkill(name: "BHS STEP OUT", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Standing Tumbling", level: 2),
            OfficialSkill(name: "BACK WALKOVER (BWO) - BHS", difficulty: "Advanced Level Appropriate", isSequence: true, sequenceSkills: "BWO + BHS", category: "Standing Tumbling", level: 2),
            OfficialSkill(name: "BWO - BHS STEP OUT", difficulty: "Advanced Level Appropriate", isSequence: true, sequenceSkills: "BWO + BHS Step Out", category: "Standing Tumbling", level: 2),
            OfficialSkill(name: "BHS STEP OUT - BWO", difficulty: "Advanced Level Appropriate", isSequence: true, sequenceSkills: "BHS Step Out + BWO", category: "Standing Tumbling", level: 2),
            OfficialSkill(name: "VALDEZ - BWO - BHS", difficulty: "Advanced Level Appropriate", isSequence: true, sequenceSkills: "Valdez + BWO + BHS", category: "Standing Tumbling", level: 2),
            OfficialSkill(name: "VALDEZ - BHS / BHS STEP OUT", difficulty: "Elite Level Appropriate", isSequence: true, sequenceSkills: "Valdez + BHS/BHS Step Out", category: "Standing Tumbling", level: 2),
            OfficialSkill(name: "BACK EXTENSION ROLL - BHS / BHS STEP OUT", difficulty: "Elite Level Appropriate", isSequence: true, sequenceSkills: "Back Extension Roll + BHS/BHS Step Out", category: "Standing Tumbling", level: 2),
            OfficialSkill(name: "BWO - BHS STEP OUT - BWO", difficulty: "Elite Level Appropriate", isSequence: true, sequenceSkills: "BWO + BHS Step Out + BWO", category: "Standing Tumbling", level: 2),
            OfficialSkill(name: "BWO SWITCH LEG - BHS", difficulty: "Elite Level Appropriate", isSequence: true, sequenceSkills: "BWO Switch Leg + BHS", category: "Standing Tumbling", level: 2),
            OfficialSkill(name: "BHS STEP OUT - BWO - BHS", difficulty: "Elite Level Appropriate", isSequence: true, sequenceSkills: "BHS Step Out + BWO + BHS", category: "Standing Tumbling", level: 2),
            
            // RUNNING TUMBLING
            OfficialSkill(name: "CARTWHEEL (CW) - BHS", difficulty: "Level Appropriate", isSequence: true, sequenceSkills: "Cartwheel + BHS", category: "Running Tumbling", level: 2),
            OfficialSkill(name: "ROUND OFF (RO) - BHS", difficulty: "Level Appropriate", isSequence: true, sequenceSkills: "Round Off + BHS", category: "Running Tumbling", level: 2),
            OfficialSkill(name: "RO - BHS STEP OUT", difficulty: "Advanced Level Appropriate", isSequence: true, sequenceSkills: "Round Off + BHS Step Out", category: "Running Tumbling", level: 2),
            OfficialSkill(name: "CW - BHS STEP OUT", difficulty: "Advanced Level Appropriate", isSequence: true, sequenceSkills: "Cartwheel + BHS Step Out", category: "Running Tumbling", level: 2),
            OfficialSkill(name: "FRONT HANDSPRING (FHS)", difficulty: "Advanced Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Running Tumbling", level: 2),
            OfficialSkill(name: "FRONT WALKOVER (FWO) - FHS", difficulty: "Advanced Level Appropriate", isSequence: true, sequenceSkills: "FWO + FHS", category: "Running Tumbling", level: 2),
            OfficialSkill(name: "FHS SERIES", difficulty: "Elite Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Running Tumbling", level: 2),
            OfficialSkill(name: "BOUNDER / FLYSPRING", difficulty: "Elite Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Running Tumbling", level: 2),
            OfficialSkill(name: "CW - BHS SERIES", difficulty: "Elite Level Appropriate", isSequence: true, sequenceSkills: "Cartwheel + BHS Series", category: "Running Tumbling", level: 2),
            OfficialSkill(name: "RO - BHS SERIES", difficulty: "Elite Level Appropriate", isSequence: true, sequenceSkills: "Round Off + BHS Series", category: "Running Tumbling", level: 2),
            OfficialSkill(name: "FWO - RO - BHS / BHS SERIES", difficulty: "Elite Level Appropriate", isSequence: true, sequenceSkills: "FWO + Round Off + BHS/BHS Series", category: "Running Tumbling", level: 2),
            OfficialSkill(name: "CW - BHS STEP OUT - BWO - BHS / BHS SERIES", difficulty: "Elite Level Appropriate", isSequence: true, sequenceSkills: "Cartwheel + BHS Step Out + BWO + BHS/BHS Series", category: "Running Tumbling", level: 2),
            
            // JUMPS (Common cheer jumps not in official skills)
            OfficialSkill(name: "TOE TOUCH", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Jumps", level: 2),
            OfficialSkill(name: "PIKE JUMP", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Jumps", level: 2),
            OfficialSkill(name: "HURDLER", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Jumps", level: 2),
            OfficialSkill(name: "DOUBLE TOE TOUCH", difficulty: "Advanced Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Jumps", level: 2),
            OfficialSkill(name: "TRIPLE TOE TOUCH", difficulty: "Elite Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Jumps", level: 2),
            
            // PYRAMIDS (Common pyramid skills)
            OfficialSkill(name: "LIBERTY", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Pyramids", level: 2),
            OfficialSkill(name: "HEEL STRETCH", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Pyramids", level: 2),
            OfficialSkill(name: "SCORPION", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Pyramids", level: 2),
            OfficialSkill(name: "CUPIE", difficulty: "Advanced Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Pyramids", level: 2),
            OfficialSkill(name: "REWIND", difficulty: "Elite Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Pyramids", level: 2)
        ]
    }
    
    // Level 3–7 skills loaded from official markdown (fallbacks if missing)
    private func getLevel3Skills() -> [OfficialSkill] {
        let parsed = loadSkillsFromMarkdown(file: "Level3Skills", level: 3)
        if !parsed.isEmpty { return parsed }
        
        return [
            // STUNTS - INVERSION STYLE
            OfficialSkill(name: "Inversion from ground level to prep level 1 leg stunt", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Inversion Style", level: 3),
            OfficialSkill(name: "Inversion from ground level to extension", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Inversion Style", level: 3),
            
            // STUNTS - RELEASE STYLE
            OfficialSkill(name: "Release to prep level or below", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Release Style", level: 3),
            OfficialSkill(name: "Tic toc at prep level (lib to lib)", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Release Style", level: 3),
            
            // STUNTS - TWISTING
            OfficialSkill(name: "1/2 twisting transition to below prep level", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Twisting", level: 3),
            OfficialSkill(name: "1/2 twisting transition to prep level", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Twisting", level: 3),
            
            // STANDING TUMBLING
            OfficialSkill(name: "BACK HANDSPRING (BHS)", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Standing Tumbling", level: 3),
            OfficialSkill(name: "BHS STEP OUT", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Standing Tumbling", level: 3),
            
            // RUNNING TUMBLING
            OfficialSkill(name: "CARTWHEEL (CW) - BHS", difficulty: "Level Appropriate", isSequence: true, sequenceSkills: "Cartwheel + BHS", category: "Running Tumbling", level: 3),
            OfficialSkill(name: "ROUND OFF (RO) - BHS", difficulty: "Level Appropriate", isSequence: true, sequenceSkills: "Round Off + BHS", category: "Running Tumbling", level: 3)
        ]
    }
    
    private func getLevel4Skills() -> [OfficialSkill] {
        let parsed = loadSkillsFromMarkdown(file: "Level4Skills", level: 4)
        if !parsed.isEmpty { return parsed }
        
        return [
            // STUNTS - INVERSION STYLE
            OfficialSkill(name: "Inversion from ground level to prep level 1 leg stunt", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Inversion Style", level: 4),
            OfficialSkill(name: "Inversion from ground level to extension", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Inversion Style", level: 4),
            
            // STUNTS - RELEASE STYLE
            OfficialSkill(name: "Release from prep level to prep level", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Release Style", level: 4),
            OfficialSkill(name: "Tic toc at prep level (lib to lib)", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Release Style", level: 4)
        ]
    }
    
    private func getLevel5Skills() -> [OfficialSkill] {
        let parsed = loadSkillsFromMarkdown(file: "Level5Skills", level: 5)
        if !parsed.isEmpty { return parsed }
        return [
            // STUNTS - INVERSION STYLE
            OfficialSkill(name: "Inversion from ground level to prep level 1 leg stunt", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Inversion Style", level: 5),
            OfficialSkill(name: "Inversion from ground level to extension", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Inversion Style", level: 5),
            OfficialSkill(name: "Inversion from prep level to extension", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Inversion Style", level: 5),
            
            // STUNTS - RELEASE STYLE
            OfficialSkill(name: "Release from prep level to prep level", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Release Style", level: 5),
            OfficialSkill(name: "Release from prep level to extension", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Release Style", level: 5),
            OfficialSkill(name: "Release from extension to prep level", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Release Style", level: 5),
            OfficialSkill(name: "Release from extension to extension", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Release Style", level: 5),
            OfficialSkill(name: "Tic toc at prep level (lib to lib)", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Release Style", level: 5),
            OfficialSkill(name: "Tic toc at extension (lib to lib)", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Release Style", level: 5),
            OfficialSkill(name: "Tic toc lib to lib (high to high)", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Release Style", level: 5),
            
            // STUNTS - TWISTING
            OfficialSkill(name: "1/2 twisting transition to below prep level", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Twisting", level: 5),
            OfficialSkill(name: "1/2 twisting transition to prep level", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Twisting", level: 5),
            OfficialSkill(name: "1/2 twisting transition to extension", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Twisting", level: 5),
            OfficialSkill(name: "1 twisting transition to below prep level", difficulty: "Advanced Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Twisting", level: 5),
            OfficialSkill(name: "1 twisting transition to prep level", difficulty: "Advanced Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Twisting", level: 5),
            
            // STANDING TUMBLING
            OfficialSkill(name: "BACK HANDSPRING (BHS)", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Standing Tumbling", level: 5),
            OfficialSkill(name: "BHS STEP OUT", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Standing Tumbling", level: 5),
            OfficialSkill(name: "BHS - BHS", difficulty: "Level Appropriate", isSequence: true, sequenceSkills: "BHS + BHS", category: "Standing Tumbling", level: 5),
            OfficialSkill(name: "BHS - BACK TUCK", difficulty: "Advanced Level Appropriate", isSequence: true, sequenceSkills: "BHS + Back Tuck", category: "Standing Tumbling", level: 5),
            OfficialSkill(name: "BHS - BACK LAYOUT", difficulty: "Elite Level Appropriate", isSequence: true, sequenceSkills: "BHS + Back Layout", category: "Standing Tumbling", level: 5),
            
            // RUNNING TUMBLING
            OfficialSkill(name: "CARTWHEEL (CW) - BHS", difficulty: "Level Appropriate", isSequence: true, sequenceSkills: "Cartwheel + BHS", category: "Running Tumbling", level: 5),
            OfficialSkill(name: "ROUND OFF (RO) - BHS", difficulty: "Level Appropriate", isSequence: true, sequenceSkills: "Round Off + BHS", category: "Running Tumbling", level: 5),
            OfficialSkill(name: "RO - BACK TUCK", difficulty: "Advanced Level Appropriate", isSequence: true, sequenceSkills: "Round Off + Back Tuck", category: "Running Tumbling", level: 5),
            OfficialSkill(name: "RO - BACK LAYOUT", difficulty: "Elite Level Appropriate", isSequence: true, sequenceSkills: "Round Off + Back Layout", category: "Running Tumbling", level: 5),
            OfficialSkill(name: "RO - BHS - BACK TUCK", difficulty: "Elite Level Appropriate", isSequence: true, sequenceSkills: "Round Off + BHS + Back Tuck", category: "Running Tumbling", level: 5),
            
            // TOSSES
            OfficialSkill(name: "Toss to prep level", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Tosses", level: 5),
            OfficialSkill(name: "Toss to extension", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Tosses", level: 5),
            OfficialSkill(name: "Toss to stretch", difficulty: "Advanced Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Tosses", level: 5),
            OfficialSkill(name: "Toss lib", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Tosses", level: 5),
            OfficialSkill(name: "Toss heel stretch", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Tosses", level: 5),
            OfficialSkill(name: "Toss scorpion", difficulty: "Advanced Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Tosses", level: 5),
            OfficialSkill(name: "Toss cupie", difficulty: "Elite Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Tosses", level: 5),
            
            // JUMPS (Common cheer jumps not in official skills)
            OfficialSkill(name: "TOE TOUCH", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Jumps", level: 5),
            OfficialSkill(name: "PIKE JUMP", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Jumps", level: 5),
            OfficialSkill(name: "HURDLER", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Jumps", level: 5),
            OfficialSkill(name: "DOUBLE TOE TOUCH", difficulty: "Advanced Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Jumps", level: 5),
            OfficialSkill(name: "TRIPLE TOE TOUCH", difficulty: "Elite Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Jumps", level: 5),
            
            // PYRAMIDS (Common pyramid skills)
            OfficialSkill(name: "LIBERTY", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Pyramids", level: 5),
            OfficialSkill(name: "HEEL STRETCH", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Pyramids", level: 5),
            OfficialSkill(name: "SCORPION", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Pyramids", level: 5),
            OfficialSkill(name: "CUPIE", difficulty: "Advanced Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Pyramids", level: 5),
            OfficialSkill(name: "REWIND", difficulty: "Elite Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Pyramids", level: 5)
        ]
    }
    
    private func getLevel6Skills() -> [OfficialSkill] {
        let junior = loadSkillsFromMarkdown(file: "Level6JuniorSkills", level: 6)
        let worlds = loadSkillsFromMarkdown(file: "Level6WorldsSkills", level: 6)
        let merged = mergeUnique(junior, worlds)
        if !merged.isEmpty { return merged }
        return [OfficialSkill(name: "Tic toc lib to lib (high to high)", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Release Style", level: 6)]
    }
    
    private func getLevel7Skills() -> [OfficialSkill] {
        let parsed = loadSkillsFromMarkdown(file: "Level7WorldsSkills", level: 7)
        if !parsed.isEmpty { return parsed }
        return [OfficialSkill(name: "Rewind to extended 1 leg stunt", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Release Style", level: 7)]
    }
    
    // MARK: - Preloading for Performance
    
    /// Preloads skills in background to improve app responsiveness
    func preloadSkills() async {
        await withCheckedContinuation { continuation in
            self.getAllSkills { _ in
                continuation.resume()
            }
        }
    }
    
    /// Safe preload that doesn't block on errors
    func safePreloadSkills() async {
        // Skip preloading during app startup - let it happen on-demand
        // This prevents blocking the initial loading screen
        print("🚀 OfficialSkillsData: Skipping preload for faster startup")
    }
}

