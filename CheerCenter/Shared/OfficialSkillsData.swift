import Foundation

// MARK: - Official Skills Data Manager

public class OfficialSkillsData {
    static let shared = OfficialSkillsData()

    private var allCachedSkills: [OfficialSkill]?
    private var isLoading = false
    private var loadingCompletionHandlers: [(Bool) -> Void] = []
    private var levelCache: [Int: [OfficialSkill]] = [:]

    private init() {
        // Don't load skills on init - use lazy loading instead
    }

    // MARK: - Public API
    
    public func getAllSkills(completion: @escaping ([OfficialSkill]) -> Void) {
        if let cached = allCachedSkills {
            completion(cached)
            return
        }
        
        loadingCompletionHandlers.append { _ in
            completion(self.allCachedSkills ?? [])
        }
        
        if !isLoading {
            loadAllSkillsAsync()
        }
    }
    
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
        }
        
        let skills = loadAllSkills()
        allCachedSkills = skills
        return skills
    }
    
    public func getSkillsForLevel(_ level: Int) -> [OfficialSkill] {
        if let cached = levelCache[level] {
            return cached
        }
        
        let skills = loadSkillsForLevel(level)
        levelCache[level] = skills
        return skills
    }
    
    public func getSkillsForLevel(_ level: Int, completion: @escaping ([OfficialSkill]) -> Void) {
        if let cached = levelCache[level] {
            completion(cached)
            return
        }
        
        DispatchQueue.global(qos: .userInitiated).async {
            let skills = self.loadSkillsForLevel(level)
            DispatchQueue.main.async {
                self.levelCache[level] = skills
                completion(skills)
            }
        }
    }
    
    public func getSkillsForSameLevel(as skill: OfficialSkill) -> [OfficialSkill] {
        return getSkillsForLevel(skill.level)
    }
    
    public func findOfficialSkill(name: String, difficulty: String) -> OfficialSkill? {
        let allSkills = getAllSkillsSync()
        return allSkills.first { $0.name == name && $0.difficulty == difficulty }
    }
    
    // MARK: - Private Implementation
    
    private func loadAllSkillsAsync() {
        isLoading = true
        
        DispatchQueue.global(qos: .userInitiated).async {
            let skills = self.loadAllSkills()
            
            DispatchQueue.main.async {
                self.allCachedSkills = skills
                self.isLoading = false
                
                for handler in self.loadingCompletionHandlers {
                    handler(true)
                }
                self.loadingCompletionHandlers.removeAll()
            }
        }
    }
    
    private func loadAllSkills() -> [OfficialSkill] {
        var allSkills: [OfficialSkill] = []
        
        // Load skills for levels 1-6
        for level in 1...6 {
            let levelSkills = MarkdownParser.loadSkillsFromMarkdown(file: "Level\(level)", level: level)
            allSkills = mergeUnique(allSkills, levelSkills)
        }
        
        return allSkills
    }
    
    private func loadSkillsForLevel(_ level: Int) -> [OfficialSkill] {
        return MarkdownParser.loadSkillsFromMarkdown(file: "Level\(level)", level: level)
    }
    
    private func mergeUnique(_ a: [OfficialSkill], _ b: [OfficialSkill]) -> [OfficialSkill] {
        var result = a
        let existingIds = Set(a.map { $0.id })
        
        for skill in b {
            if !existingIds.contains(skill.id) {
                result.append(skill)
            }
        }
        
        return result
    }
}
