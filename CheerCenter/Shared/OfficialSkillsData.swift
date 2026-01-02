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

    // MARK: - File Name Constants

    private static let level6JuniorSkillsFileName = "Level6JuniorSkills"
    private static let level6WorldsSkillsFileName = "Level6WorldsSkills"
    private static func levelSkillsFileName(for level: Int) -> String {
        "Level\(level)Skills"
    }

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
    @available(*, deprecated, message: "Use async getAllSkills() instead")
    public nonisolated func getAllSkills(
        completion: @escaping (Result<[OfficialSkill], Error>) -> Void
    ) {
        Task { [weak self] in
            guard let self else { return }
            do {
                let skills = try await self.getAllSkills()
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

        // Optimistic check: if we have all skills, filter from there
        if let all = allCachedSkills {
            let filtered = all.filter { $0.level == level }
            if !filtered.isEmpty {
                levelCache[level] = filtered
                return filtered
            }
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
    @available(*, deprecated, message: "Use async getSkillsForLevel(_:) instead")
    public nonisolated func getSkillsForLevel(
        _ level: Int, completion: @escaping (Result<[OfficialSkill], Error>) -> Void
    ) {
        Task { [weak self] in
            guard let self else { return }
            let skills = await self.getSkillsForLevel(level)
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

    /// Determines if a skill represents a stunt skill using its tags and category
    /// - Parameter skill: The skill to classify
    /// - Returns: True if the skill is a stunt skill
    nonisolated public func isStuntSkill(_ skill: OfficialSkill) -> Bool {
        skill.tags.contains(.stunt)
            || skill.category.localizedCaseInsensitiveContains("stunt")
            || skill.category.localizedCaseInsensitiveContains("partner")
    }

    /// Determines if a skill represents a tumbling skill using its tags and category
    /// - Parameter skill: The skill to classify
    /// - Returns: True if the skill is a tumbling skill
    nonisolated public func isTumblingSkill(_ skill: OfficialSkill) -> Bool {
        skill.tags.contains(.tumbling)
            || skill.category.localizedCaseInsensitiveContains("tumbling")
    }

    /// Determines if a skill represents a jump skill using its tags and category
    /// - Parameter skill: The skill to classify
    /// - Returns: True if the skill is a jump skill
    nonisolated public func isJumpSkill(_ skill: OfficialSkill) -> Bool {
        skill.tags.contains(.jump)
            || skill.category.localizedCaseInsensitiveContains("jump")
    }

    /// Determines if a skill represents a toss skill using its tags and category
    /// - Parameter skill: The skill to classify
    /// - Returns: True if the skill is a toss skill
    nonisolated public func isTossSkill(_ skill: OfficialSkill) -> Bool {
        skill.tags.contains(.toss)
            || skill.category.localizedCaseInsensitiveContains("toss")
    }

    /// Determines if a skill represents a running tumbling skill using its tags
    /// - Parameter skill: The skill to classify
    /// - Returns: True if the skill is a running tumbling skill
    nonisolated public func isRunningTumblingSkill(_ skill: OfficialSkill) -> Bool {
        skill.tags.contains(.tumbling) && skill.tags.contains(.running)
    }

    // MARK: - String-Based Classification Methods
    // These methods provide heuristic classification for when only the skill name is available.

    /// Determines if a skill name represents a stunt skill
    /// - Parameter skillName: The skill name to classify
    /// - Returns: True if the skill is likely a stunt skill
    nonisolated public func isStuntSkillName(_ skillName: String) -> Bool {
        let lowercasedName = skillName.lowercased()
        return Self.stuntKeywords.contains { lowercasedName.contains($0) }
    }

    /// Determines if a skill name represents a tumbling skill
    /// - Parameter skillName: The skill name to classify
    /// - Returns: True if the skill is likely a tumbling skill
    nonisolated public func isTumblingSkillName(_ skillName: String) -> Bool {
        let lowercasedName = skillName.lowercased()
        return Self.tumblingKeywords.contains { lowercasedName.contains($0) }
    }

    /// Determines if a skill name represents a jump skill
    /// - Parameter skillName: The skill name to classify
    /// - Returns: True if the skill is likely a jump skill
    nonisolated public func isJumpSkillName(_ skillName: String) -> Bool {
        let lowercasedName = skillName.lowercased()
        return Self.jumpKeywords.contains { lowercasedName.contains($0) }
    }

    /// Determines if a skill name represents a toss skill
    /// - Parameter skillName: The skill name to classify
    /// - Returns: True if the skill is likely a toss skill
    nonisolated public func isTossSkillName(_ skillName: String) -> Bool {
        let lowercasedName = skillName.lowercased()
        return Self.tossKeywords.contains { lowercasedName.contains($0) }
    }

    /// Determines if a skill name represents a running tumbling skill
    /// - Parameter skillName: The skill name to classify
    /// - Returns: True if the skill is likely a running tumbling skill
    nonisolated public func isRunningTumblingSkillName(_ skillName: String) -> Bool {
        let lowercasedName = skillName.lowercased()
        return Self.runningTumblingKeywords.contains { lowercasedName.contains($0) }
    }

    // MARK: - Legacy String-Based Classification Methods
    // These are kept for backward compatibility when only skill names are available
    // Prefer using the OfficialSkill-based methods above when possible

    /// Determines if a skill name represents a stunt skill (Legacy - prefer isStuntSkill(_: OfficialSkill))
    /// - Parameter skillName: The skill name to classify
    /// - Returns: True if the skill is a stunt skill
    @available(
        *, deprecated,
        message:
            "Use isStuntSkill(_: OfficialSkill) when you have the skill object, or isStuntSkillName(_:) for string checks"
    )
    nonisolated public func isStuntSkill(_ skillName: String) -> Bool {
        isStuntSkillName(skillName)
    }

    /// Determines if a skill name represents a tumbling skill (Legacy - prefer isTumblingSkill(_: OfficialSkill))
    /// - Parameter skillName: The skill name to classify
    /// - Returns: True if the skill is a tumbling skill
    @available(
        *, deprecated,
        message:
            "Use isTumblingSkill(_: OfficialSkill) when you have the skill object, or isTumblingSkillName(_:) for string checks"
    )
    nonisolated public func isTumblingSkill(_ skillName: String) -> Bool {
        isTumblingSkillName(skillName)
    }

    /// Determines if a skill name represents a jump skill (Legacy - prefer isJumpSkill(_: OfficialSkill))
    /// - Parameter skillName: The skill name to classify
    /// - Returns: True if the skill is a jump skill
    @available(
        *, deprecated,
        message:
            "Use isJumpSkill(_: OfficialSkill) when you have the skill object, or isJumpSkillName(_:) for string checks"
    )
    nonisolated public func isJumpSkill(_ skillName: String) -> Bool {
        isJumpSkillName(skillName)
    }

    /// Determines if a skill name represents a toss skill (Legacy - prefer isTossSkill(_: OfficialSkill))
    /// - Parameter skillName: The skill name to classify
    /// - Returns: True if the skill is a toss skill
    @available(
        *, deprecated,
        message:
            "Use isTossSkill(_: OfficialSkill) when you have the skill object, or isTossSkillName(_:) for string checks"
    )
    nonisolated public func isTossSkill(_ skillName: String) -> Bool {
        isTossSkillName(skillName)
    }

    /// Determines if a skill name represents a running tumbling skill (Legacy - prefer isRunningTumblingSkill(_: OfficialSkill))
    /// - Parameter skillName: The skill name to classify
    /// - Returns: True if the skill is a running tumbling skill
    @available(
        *, deprecated,
        message:
            "Use isRunningTumblingSkill(_: OfficialSkill) when you have the skill object, or isRunningTumblingSkillName(_:) for string checks"
    )
    nonisolated public func isRunningTumblingSkill(_ skillName: String) -> Bool {
        isRunningTumblingSkillName(skillName)
    }

    // MARK: - Private Implementation

    private func loadAllSkills() async throws -> [OfficialSkill] {
        // Use TaskGroup to load all levels in parallel
        try await withThrowingTaskGroup(of: [OfficialSkill].self) { group in
            for level in 1...6 {
                group.addTask { [weak self] in
                    guard let self else { return [] }
                    return try self.loadSkillsForLevel(level)
                }
            }

            // Collect all skills first, then deduplicate efficiently using Dictionary
            var allSkillsArrays: [[OfficialSkill]] = []
            for try await levelSkills in group {
                allSkillsArrays.append(levelSkills)
            }

            // Deduplicate using Dictionary for O(n) performance instead of O(n*m) with mergeUnique
            var uniqueSkills: [String: OfficialSkill] = [:]
            for skillsArray in allSkillsArrays {
                for skill in skillsArray {
                    uniqueSkills[skill.id] = skill
                }
            }

            return Array(uniqueSkills.values)
        }
    }

    private nonisolated func loadSkillsForLevel(_ level: Int) throws -> [OfficialSkill] {
        // Level 6 has two separate files: Level6JuniorSkills and Level6WorldsSkills
        if level == 6 {
            var allSkills: [OfficialSkill] = []

            // Try to load Junior level 6 skills
            let juniorSkills = MarkdownParser.loadSkillsFromMarkdown(
                file: Self.level6JuniorSkillsFileName, level: level)
            allSkills.append(contentsOf: juniorSkills)

            // Try to load Worlds level 6 skills and merge to avoid duplicates
            let worldsSkills = MarkdownParser.loadSkillsFromMarkdown(
                file: Self.level6WorldsSkillsFileName, level: level)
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

            // Inject Standard Jumps
            let jumps = OfficialSkillsData.getStandardJumps(for: level)
            allSkills = mergeUnique(allSkills, jumps)

            // Inject Hybrid Skills
            let hybridSkills = OfficialSkillsData.getHybridSkills(for: level)
            allSkills = mergeUnique(allSkills, hybridSkills)

            guard !allSkills.isEmpty else {
                throw SkillsDataError.noSkillsFound(level: level)
            }

            return allSkills
        } else {
            // For other levels, use the standard naming convention
            var skills = MarkdownParser.loadSkillsFromMarkdown(
                file: Self.levelSkillsFileName(for: level), level: level)

            if skills.isEmpty {
                switch level {
                case 1: skills = OfficialSkillsData.level1SkillsFallback
                case 2: skills = OfficialSkillsData.level2SkillsFallback
                case 3: skills = OfficialSkillsData.level3SkillsFallback
                case 4: skills = OfficialSkillsData.level4SkillsFallback
                case 5: skills = OfficialSkillsData.level5SkillsFallback
                default: break
                }
            }

            // Inject Standard Jumps
            let jumps = OfficialSkillsData.getStandardJumps(for: level)
            skills = mergeUnique(skills, jumps)

            // Inject Hybrid Skills
            let hybridSkills = OfficialSkillsData.getHybridSkills(for: level)
            skills = mergeUnique(skills, hybridSkills)

            guard !skills.isEmpty else {
                throw SkillsDataError.noSkillsFound(level: level)
            }
            return skills
        }
    }

    private nonisolated func mergeUnique(
        _ firstList: [OfficialSkill], _ secondList: [OfficialSkill]
    ) -> [OfficialSkill] {
        let existingIds = Set(firstList.map { $0.id })
        let newSkills = secondList.filter { !existingIds.contains($0.id) }
        return firstList + newSkills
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

// MARK: - Official Skill Data Model

public struct OfficialSkill: Identifiable, Sendable {
    public let id: String
    public let name: String
    public let difficulty: String
    public let isSequence: Bool
    public let sequenceSkills: String?
    public let category: String
    public let level: Int

    public let tags: Set<SkillTag>

    public init(
        name: String, difficulty: String, isSequence: Bool, sequenceSkills: String? = nil,
        category: String, level: Int, tags: Set<SkillTag> = []
    ) {
        // Create unique ID combining level, category, difficulty, and name
        // This ensures uniqueness even if the same skill name appears in multiple categories
        // Handle empty strings and normalize for consistent IDs
        let normalizedCategory =
            category.isEmpty
            ? "unknown" : category.replacingOccurrences(of: " ", with: "_").lowercased()
        let normalizedDifficulty =
            difficulty.isEmpty
            ? "level_appropriate" : difficulty.replacingOccurrences(of: " ", with: "_").lowercased()
        let normalizedName =
            name.isEmpty ? "unnamed" : name.replacingOccurrences(of: " ", with: "_").lowercased()

        // Sanitize to remove any characters that might cause issues
        let sanitize: (String) -> String = { str in
            str.replacingOccurrences(of: "/", with: "_")
                .replacingOccurrences(of: "\\", with: "_")
                .replacingOccurrences(of: "|", with: "_")
                .replacingOccurrences(of: ":", with: "_")
                .replacingOccurrences(of: ";", with: "_")
                .replacingOccurrences(of: ",", with: "_")
                .replacingOccurrences(of: ".", with: "_")
                .replacingOccurrences(of: "?", with: "_")
                .replacingOccurrences(of: "!", with: "_")
                .replacingOccurrences(of: "(", with: "_")
                .replacingOccurrences(of: ")", with: "_")
                .replacingOccurrences(of: "[", with: "_")
                .replacingOccurrences(of: "]", with: "_")
                .replacingOccurrences(of: "{", with: "_")
                .replacingOccurrences(of: "}", with: "_")
        }

        let categoryKey = sanitize(normalizedCategory)
        let difficultyKey = sanitize(normalizedDifficulty)
        let nameKey = sanitize(normalizedName)

        self.id = "\(level)-\(categoryKey)-\(difficultyKey)-\(nameKey)"
        self.name = name
        self.difficulty = difficulty
        self.isSequence = isSequence
        self.sequenceSkills = sequenceSkills
        self.category = category
        self.level = level

        // Auto-generate tags if none are provided
        if tags.isEmpty {
            self.tags = TaggingService.generateTags(
                for: name,
                category: category,
                difficulty: difficulty,
                level: level
            )
        } else {
            self.tags = tags
        }
    }
}

// MARK: - Skill Tag Enum

/// Semantic tags describing attributes of a cheerleading skill
public enum SkillTag: Hashable, Sendable {
    // MARK: - Structural Categories
    case stunt
    case tumbling
    case jump
    case toss
    case pyramid

    // MARK: - Level & Difficulty
    case level(Int)
    case difficulty(String)  // "Elite", "Advanced", "Level Appropriate"

    // MARK: - Stunt Attributes
    case coed
    case assisted  // "with bracer"
    case inversion
    case release
    case dismount

    // MARK: - Position/Height
    case groundLevel
    case waistLevel
    case prepLevel
    case extendedLevel

    // MARK: - Movement
    case twist(Double)  // 0.25, 0.5, 1.0, 2.0
    case rotation(String)  // "forward", "backward"

    // MARK: - Specific Skill Types
    case ticToc
    case switchUp
    case lib
    case bodyPosition

    // MARK: - Tumbling Specific
    case standing
    case running
}
