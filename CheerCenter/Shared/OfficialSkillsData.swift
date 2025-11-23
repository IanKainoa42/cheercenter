import Foundation

// MARK: - Official Skills Data Manager

/// A singleton class that manages official cheerleading skills data with caching and async loading capabilities.
/// Provides access to skills by level, category, and difficulty with efficient caching mechanisms.
public class OfficialSkillsData {
    public static let shared = OfficialSkillsData()
    public static let skillsDidUpdateNotification = NSNotification.Name(
        "OfficialSkillsDataDidUpdate")

    // MARK: - Public Properties
    @Published public private(set) var isDataReady = false

    // MARK: - Private Properties

    private var allCachedSkills: [OfficialSkill]?
    private var isLoading = false
    private var loadingCompletionHandlers: [(Result<[OfficialSkill], Error>) -> Void] = []
    private var levelCache: [Int: [OfficialSkill]] = [:]
    private let cacheQueue = DispatchQueue(
        label: "com.cheercenter.officialskills.cache", attributes: .concurrent)

    // MARK: - Classification Constants

    private static let stuntKeywords: Set<String> = [
        "stunt", "liberty", "extended", "prep", "cradle",
        "dismount", "toss", "throw",
    ]
    private static let tumblingKeywords: Set<String> = [
        "handspring", "back", "front", "roundoff", "cartwheel",
        "walkover", "tuck", "layout", "full", "double", "triple",
    ]
    private static let jumpKeywords: Set<String> = [
        "jump", "toe", "touch", "pike", "straddle",
        "herkie", "hurdler",
    ]
    private static let tossKeywords: Set<String> = [
        "toss", "throw", "helicopter", "rewind",
    ]
    private static let runningTumblingKeywords: Set<String> = [
        "round off", "back handspring", "back tuck", "back layout",
        "running", "cartwheel", "roundoff",
    ]

    private init() {
        // Don't load skills on init - use lazy loading instead
    }

    /// Clears all cached skills data, forcing a reload on next access
    /// Useful when skill data structure changes (e.g., ID format updates)
    public func clearCache() {
        cacheQueue.async(flags: .barrier) {
            self.allCachedSkills = nil
            self.levelCache.removeAll()
            self.isDataReady = false
        }
    }

    /// Retrieves all official skills asynchronously with completion handler
    /// - Parameter completion: Completion handler that receives the skills array or an error
    public func getAllSkills(completion: @escaping (Result<[OfficialSkill], Error>) -> Void) {
        cacheQueue.async(flags: .barrier) {
            if let cached = self.allCachedSkills {
                DispatchQueue.main.async {
                    completion(.success(cached))
                }
                return
            }

            // Add completion handler and check loading state atomically
            self.loadingCompletionHandlers.append(completion)

            guard !self.isLoading else { return }
            self.loadAllSkillsAsync()
        }
    }

    /// Retrieves all official skills asynchronously using async/await
    /// - Returns: Array of all official skills
    /// - Throws: Error if skills cannot be loaded
    public func getAllSkills() async throws -> [OfficialSkill] {
        try await withCheckedThrowingContinuation { continuation in
            getAllSkills { result in
                continuation.resume(with: result)
            }
        }
    }

    /// Retrieves all official skills synchronously (blocks calling thread)
    /// - Returns: Array of all official skills
    /// - Warning: This method blocks the calling thread and should be used sparingly
    public func getAllSkillsSync() -> [OfficialSkill] {
        guard isDataReady else { return [] }
        return cacheQueue.sync {
            allCachedSkills ?? []
        }
    }

    /// Retrieves skills for a specific level synchronously
    /// - Parameter level: The skill level (1-6)
    /// - Returns: Array of skills for the specified level
    public func getSkillsForLevel(_ level: Int) -> [OfficialSkill] {
        guard isDataReady else { return [] }
        return cacheQueue.sync {
            levelCache[level] ?? []
        }
    }

    /// Retrieves skills for a specific level asynchronously with completion handler
    /// - Parameters:
    ///   - level: The skill level (1-6)
    ///   - completion: Completion handler that receives the skills array or an error
    public func getSkillsForLevel(
        _ level: Int, completion: @escaping (Result<[OfficialSkill], Error>) -> Void
    ) {
        // Check cache synchronously first
        var cachedSkills: [OfficialSkill]?
        cacheQueue.sync {
            cachedSkills = self.levelCache[level]
        }

        // If found in cache, return immediately
        if let cached = cachedSkills {
            DispatchQueue.main.async {
                completion(.success(cached))
            }
            return
        }

        // Cache miss - load skills asynchronously
        DispatchQueue.global(qos: .userInitiated).async {
            do {
                let skills = try self.loadSkillsForLevel(level)
                self.cacheQueue.async(flags: .barrier) {
                    self.levelCache[level] = skills
                }
                DispatchQueue.main.async {
                    completion(.success(skills))
                }
            } catch {
                DispatchQueue.main.async {
                    completion(.failure(error))
                }
            }
        }
    }

    /// Finds a specific official skill by name and difficulty
    /// - Parameters:
    ///   - name: The skill name
    ///   - difficulty: The skill difficulty
    /// - Returns: The matching skill if found, nil otherwise
    public func findOfficialSkill(name: String, difficulty: String) -> OfficialSkill? {
        let allSkills = getAllSkillsSync()
        return allSkills.first { $0.name == name && $0.difficulty == difficulty }
    }

    /// Finds a specific official skill by name and difficulty asynchronously
    /// - Parameters:
    ///   - name: The skill name
    ///   - difficulty: The skill difficulty
    ///   - completion: Completion handler that receives the matching skill or nil
    public func findOfficialSkill(
        name: String, difficulty: String, completion: @escaping (OfficialSkill?) -> Void
    ) {
        getAllSkills { result in
            switch result {
            case .success(let skills):
                let found = skills.first { $0.name == name && $0.difficulty == difficulty }
                completion(found)
            case .failure:
                completion(nil)
            }
        }
    }

    /// Finds a specific official skill by name and difficulty using async/await
    /// - Parameters:
    ///   - name: The skill name
    ///   - difficulty: The skill difficulty
    /// - Returns: The matching skill if found, nil otherwise
    public func findOfficialSkill(name: String, difficulty: String) async -> OfficialSkill? {
        do {
            let skills = try await getAllSkills()
            return skills.first { $0.name == name && $0.difficulty == difficulty }
        } catch {
            return nil
        }
    }

    // MARK: - Skill Classification Methods

    /// Determines if a skill name represents a stunt skill
    /// - Parameter skillName: The skill name to classify
    /// - Returns: True if the skill is a stunt skill
    public func isStuntSkill(_ skillName: String) -> Bool {
        let lowercasedName = skillName.lowercased()
        return Self.stuntKeywords.contains { lowercasedName.contains($0) }
    }

    /// Determines if a skill name represents a tumbling skill
    /// - Parameter skillName: The skill name to classify
    /// - Returns: True if the skill is a tumbling skill
    public func isTumblingSkill(_ skillName: String) -> Bool {
        let lowercasedName = skillName.lowercased()
        return Self.tumblingKeywords.contains { lowercasedName.contains($0) }
    }

    /// Determines if a skill name represents a jump skill
    /// - Parameter skillName: The skill name to classify
    /// - Returns: True if the skill is a jump skill
    public func isJumpSkill(_ skillName: String) -> Bool {
        let lowercasedName = skillName.lowercased()
        return Self.jumpKeywords.contains { lowercasedName.contains($0) }
    }

    /// Determines if a skill name represents a toss skill
    /// - Parameter skillName: The skill name to classify
    /// - Returns: True if the skill is a toss skill
    public func isTossSkill(_ skillName: String) -> Bool {
        let lowercasedName = skillName.lowercased()
        return Self.tossKeywords.contains { lowercasedName.contains($0) }
    }

    /// Determines if a skill name represents a running tumbling skill
    /// - Parameter skillName: The skill name to classify
    /// - Returns: True if the skill is a running tumbling skill
    public func isRunningTumblingSkill(_ skillName: String) -> Bool {
        let lowercasedName = skillName.lowercased()
        return Self.runningTumblingKeywords.contains { lowercasedName.contains($0) }
    }

    // MARK: - Private Implementation

    private func loadAllSkillsAsync() {
        isLoading = true

        // Use lower priority queue to avoid blocking main thread operations
        DispatchQueue.global(qos: .utility).async {
            do {
                let skills = try self.loadAllSkills()
                self.handleLoadingSuccess(skills)
            } catch {
                self.handleLoadingFailure(error)
            }
        }
    }

    private func handleLoadingSuccess(_ skills: [OfficialSkill]) {
        cacheQueue.async(flags: .barrier) {
            self.allCachedSkills = skills
            self.isLoading = false
            self.isDataReady = true  // Set data ready flag

            let handlers = self.loadingCompletionHandlers
            self.loadingCompletionHandlers.removeAll()

            DispatchQueue.main.async {
                // Post notification that skills are updated
                NotificationCenter.default.post(name: Self.skillsDidUpdateNotification, object: nil)

                for handler in handlers {
                    handler(.success(skills))
                }
            }
        }
    }

    private func handleLoadingFailure(_ error: Error) {
        cacheQueue.async(flags: .barrier) {
            self.isLoading = false

            let handlers = self.loadingCompletionHandlers
            self.loadingCompletionHandlers.removeAll()

            DispatchQueue.main.async {
                for handler in handlers {
                    handler(.failure(error))
                }
            }
        }
    }

    private func loadAllSkills() throws -> [OfficialSkill] {
        var allSkills: [OfficialSkill] = []

        // Load skills for levels 1-6
        for level in 1...6 {
            let levelSkills = try loadSkillsForLevel(level)
            allSkills = mergeUnique(allSkills, levelSkills)
        }

        return allSkills
    }

    private func loadSkillsForLevel(_ level: Int) throws -> [OfficialSkill] {
        // Level 6 has two separate files: Level6JuniorSkills and Level6WorldsSkills
        if level == 6 {
            var allSkills: [OfficialSkill] = []

            // Try to load Junior level 6 skills
            let juniorSkills = MarkdownParser.loadSkillsFromMarkdown(
                file: "Level6JuniorSkills", level: level)
            allSkills.append(contentsOf: juniorSkills)

            // Try to load Worlds level 6 skills and merge to avoid duplicates
            let worldsSkills = MarkdownParser.loadSkillsFromMarkdown(
                file: "Level6WorldsSkills", level: level)
            allSkills = mergeUnique(allSkills, worldsSkills)

            guard !allSkills.isEmpty else {
                throw SkillsDataError.noSkillsFound(level: level)
            }

            return allSkills
        } else {
            // For other levels, use the standard naming convention
            var skills = MarkdownParser.loadSkillsFromMarkdown(
                file: "Level\(level)Skills", level: level)

            if skills.isEmpty {
                switch level {
                case 1: skills = OfficialSkillsData.level1SkillsFallback
                case 2: skills = OfficialSkillsData.level2SkillsFallback
                case 3: skills = OfficialSkillsData.level3SkillsFallback
                case 4: skills = OfficialSkillsData.level4SkillsFallback
                case 5: skills = OfficialSkillsData.level5SkillsFallback
                case 6:
                    // Level 6 has Junior and Worlds variations. We'll combine them for now or try to load both.
                    // The fallback contains both Junior and Worlds skills.
                    // If we are here, it means standard "Level6Skills" failed (which doesn't exist).
                    // We should try loading specific files first.
                    let juniorSkills = MarkdownParser.loadSkillsFromMarkdown(
                        file: "Level6JuniorSkills", level: 6)
                    let worldsSkills = MarkdownParser.loadSkillsFromMarkdown(
                        file: "Level6WorldsSkills", level: 6)

                    if !juniorSkills.isEmpty || !worldsSkills.isEmpty {
                        skills = juniorSkills + worldsSkills
                    } else {
                        skills =
                            OfficialSkillsData.level6JuniorSkillsFallback
                            + OfficialSkillsData.level6WorldsSkillsFallback
                    }
                default: break
                }
            }

            guard !skills.isEmpty else {
                throw SkillsDataError.noSkillsFound(level: level)
            }
            return skills
        }
    }

    private func mergeUnique(_ a: [OfficialSkill], _ b: [OfficialSkill]) -> [OfficialSkill] {
        let existingIds = Set(a.map { $0.id })
        let newSkills = b.filter { !existingIds.contains($0.id) }
        return a + newSkills
    }
}

// MARK: - Error Types

public enum SkillsDataError: LocalizedError {
    case noSkillsFound(level: Int)

    public var errorDescription: String? {
        switch self {
        case .noSkillsFound(let level):
            return "No skills found for level \(level)"
        }
    }
}
