import Foundation

// MARK: - Official Skills Data Manager

/// A singleton actor that manages official cheerleading skills data with caching and async loading capabilities.
/// Provides access to skills by level, category, and difficulty with efficient caching mechanisms.
public actor OfficialSkillsData {
    public static let shared = OfficialSkillsData()
    public static let skillsDidUpdateNotification = NSNotification.Name(
        "OfficialSkillsDataDidUpdate")

    // MARK: - Public Properties
    public private(set) var isDataReady = false

    // MARK: - Private Properties

    private var allCachedSkills: [OfficialSkill]?
    private var levelCache: [Int: [OfficialSkill]] = [:]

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
        self.allCachedSkills = nil
        self.levelCache.removeAll()
        self.isDataReady = false
    }

    /// Retrieves all official skills asynchronously
    /// - Returns: Array of all official skills
    /// - Throws: Error if skills cannot be loaded
    public func getAllSkills() async throws -> [OfficialSkill] {
        if let cached = allCachedSkills {
            return cached
        }

        let skills = try await loadAllSkills()
        self.allCachedSkills = skills
        self.isDataReady = true

        // Notify observers on main actor
        await MainActor.run {
            NotificationCenter.default.post(name: Self.skillsDidUpdateNotification, object: nil)
        }

        return skills
    }

    /// Retrieves all official skills with a completion handler (Legacy support)
    /// - Parameter completion: Completion handler called with result
    public nonisolated func getAllSkills(
        completion: @escaping (Result<[OfficialSkill], Error>) -> Void
    ) {
        Task {
            do {
                let skills = try await getAllSkills()
                await MainActor.run {
                    completion(.success(skills))
                }
            } catch {
                await MainActor.run {
                    completion(.failure(error))
                }
            }
        }
    }

    /// Retrieves skills for a specific level asynchronously
    /// - Parameter level: The skill level (1-6)
    /// - Returns: Array of skills for the specified level
    public func getSkillsForLevel(_ level: Int) async -> [OfficialSkill] {
        if let cached = levelCache[level] {
            return cached
        }

        do {
            let skills = try loadSkillsForLevel(level)
            levelCache[level] = skills
            return skills
        } catch {
            AppLogger.error(
                "Failed to load skills for level \(level): \(error.localizedDescription)",
                category: .coreData)
            return []
        }
    }

    /// Retrieves skills for a specific level with completion handler (Legacy support)
    public nonisolated func getSkillsForLevel(
        _ level: Int, completion: @escaping (Result<[OfficialSkill], Error>) -> Void
    ) {
        Task {
            let skills = await getSkillsForLevel(level)
            await MainActor.run {
                completion(.success(skills))
            }
        }
    }

    /// Finds a specific official skill by name and difficulty asynchronously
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
    // These are pure functions based on string matching, so they can be nonisolated

    /// Determines if a skill name represents a stunt skill
    /// - Parameter skillName: The skill name to classify
    /// - Returns: True if the skill is a stunt skill
    public nonisolated func isStuntSkill(_ skillName: String) -> Bool {
        let lowercasedName = skillName.lowercased()
        return Self.stuntKeywords.contains { lowercasedName.contains($0) }
    }

    /// Determines if a skill name represents a tumbling skill
    /// - Parameter skillName: The skill name to classify
    /// - Returns: True if the skill is a tumbling skill
    public nonisolated func isTumblingSkill(_ skillName: String) -> Bool {
        let lowercasedName = skillName.lowercased()
        return Self.tumblingKeywords.contains { lowercasedName.contains($0) }
    }

    /// Determines if a skill name represents a jump skill
    /// - Parameter skillName: The skill name to classify
    /// - Returns: True if the skill is a jump skill
    public nonisolated func isJumpSkill(_ skillName: String) -> Bool {
        let lowercasedName = skillName.lowercased()
        return Self.jumpKeywords.contains { lowercasedName.contains($0) }
    }

    /// Determines if a skill name represents a toss skill
    /// - Parameter skillName: The skill name to classify
    /// - Returns: True if the skill is a toss skill
    public nonisolated func isTossSkill(_ skillName: String) -> Bool {
        let lowercasedName = skillName.lowercased()
        return Self.tossKeywords.contains { lowercasedName.contains($0) }
    }

    /// Determines if a skill name represents a running tumbling skill
    /// - Parameter skillName: The skill name to classify
    /// - Returns: True if the skill is a running tumbling skill
    public nonisolated func isRunningTumblingSkill(_ skillName: String) -> Bool {
        let lowercasedName = skillName.lowercased()
        return Self.runningTumblingKeywords.contains { lowercasedName.contains($0) }
    }

    // MARK: - Private Implementation

    private func loadAllSkills() async throws -> [OfficialSkill] {
        // Use TaskGroup to load all levels in parallel
        return try await withThrowingTaskGroup(of: [OfficialSkill].self) { group in
            for level in 1...6 {
                group.addTask {
                    return try self.loadSkillsForLevel(level)
                }
            }

            var allSkills: [OfficialSkill] = []
            for try await levelSkills in group {
                allSkills = mergeUnique(allSkills, levelSkills)
            }

            return allSkills
        }
    }

    private nonisolated func loadSkillsForLevel(_ level: Int) throws -> [OfficialSkill] {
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

            // Check if we have Standing Tumbling skills. If not, or if list is empty, use fallback.
            let hasStandingTumbling = allSkills.contains {
                $0.category.contains("Standing Tumbling")
            }

            if allSkills.isEmpty || !hasStandingTumbling {
                // Fallback to hardcoded data if markdown files are missing/empty or incomplete
                let fallbackSkills =
                    OfficialSkillsData.level6JuniorSkillsFallback
                    + OfficialSkillsData.level6WorldsSkillsFallback
                allSkills = mergeUnique(allSkills, fallbackSkills)
            }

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

    private nonisolated func mergeUnique(_ a: [OfficialSkill], _ b: [OfficialSkill])
        -> [OfficialSkill]
    {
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
