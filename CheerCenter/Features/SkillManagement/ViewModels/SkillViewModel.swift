import Combine
import CoreData
import Foundation

enum SkillError: LocalizedError {
    case creationFailed(String)
    case validationFailed(String)
    case cacheInitializationFailed(Error)
    case contextUnavailable

    var errorDescription: String? {
        switch self {
        case .creationFailed(let entityName):
            return "Failed to create \(entityName) entity"
        case .validationFailed(let message):
            return message
        case .cacheInitializationFailed(let underlyingError):
            return "Failed to initialize skill cache: \(underlyingError.localizedDescription)"
        case .contextUnavailable:
            return "Context is no longer available"
        }
    }
}

@MainActor
public final class SkillViewModel: ObservableObject, BaseViewModel, SkillViewModelProtocol {
    @Published public var viewState = ViewState()
    internal let coreDataService: BaseCoreDataService
    internal let skillStuntAssignmentService: SkillStuntAssignmentService

    // MARK: - Initialization

    init(coreDataService: BaseCoreDataService? = nil) {
        self.coreDataService = coreDataService ?? BaseCoreDataService()
        self.skillStuntAssignmentService = SkillStuntAssignmentService(
            context: self.coreDataService.context)
        NotificationCenter.default.addObserver(
            self, selector: #selector(officialSkillsDidUpdate),
            name: OfficialSkillsData.skillsDidUpdateNotification, object: nil)
        initializeCacheIfNeeded()
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    // MARK: - Computed Properties

    var context: NSManagedObjectContext {
        coreDataService.context
    }

    private var viewContext: NSManagedObjectContext {
        coreDataService.context
    }

    // MARK: - Skill-Specific Methods

    func createEntity<T: NSManagedObject>(
        entityName: String,
        context: NSManagedObjectContext,
        configure: (T) -> Void
    ) throws -> T {
        guard let entity = NSEntityDescription.entity(forEntityName: entityName, in: context) else {
            AppLogger.info(
                "SkillViewModel: Failed to create \(entityName) entity", category: .business)
            throw SkillError.creationFailed(entityName)
        }

        let object = T(entity: entity, insertInto: context)
        configure(object)
        return object
    }

    // SkillCategoryService integration for skill categorization
    private func getCategory(by name: String) -> SkillCategory? {
        SkillCategoryService.shared.getCategory(by: name)
    }

    func getAllCategories() -> [SkillCategory] {
        SkillCategoryService.shared.getAllCategories()
    }
    // MARK: - Constants

    static let difficultyLevels = [
        "Level Appropriate", "Advanced Level Appropriate", "Elite Level Appropriate",
    ]

    // Cache for skill type checks to avoid expensive lookups
    private var stuntSkillCache: Set<String> = []
    private var tossSkillCache: Set<String> = []
    private var cacheInitialized = false
    private var cacheInitializing = false
    private var cacheError: Error?

    // MARK: - Skill Management

    func addSkill(
        to section: Section,
        name: String,
        difficulty: String,
        context: NSManagedObjectContext,
        categoryName: String? = nil
    ) {
        addSkillInternal(
            to: section,
            name: name,
            difficulty: difficulty,
            context: context,
            categoryName: categoryName,
            isSequence: false,
            sequenceSkills: nil
        )
    }

    func addSkillSequence(
        to section: Section,
        name: String,
        difficulty: String,
        sequenceSkills: String,
        context: NSManagedObjectContext,
        categoryName: String? = nil
    ) {
        // Basic validation
        if let validationError = ValidationUtils.validateNotEmpty(
            sequenceSkills, fieldName: "Sequence skills")
        {
            viewState.setError(SkillError.validationFailed(validationError))
            return
        }

        addSkillInternal(
            to: section,
            name: name,
            difficulty: difficulty,
            context: context,
            categoryName: categoryName,
            isSequence: true,
            sequenceSkills: sequenceSkills
        )
    }

    func deleteSkill(_ skill: Skill, context: NSManagedObjectContext) {
        Task {
            await withLoading {
                try await self.coreDataService.performInBackgroundAndSave { _ in
                    // Get the object in the current context before deleting
                    let skillInContext = context.object(with: skill.objectID)
                    context.delete(skillInContext)
                    return true
                }
            }
        }
    }

    // MARK: - Private Helpers

    private func addSkillInternal(
        to section: Section,
        name: String,
        difficulty: String,
        context: NSManagedObjectContext,
        categoryName: String?,
        isSequence: Bool,
        sequenceSkills: String?
    ) {
        // Basic validation
        if let validationError = ValidationUtils.validateNotEmpty(name, fieldName: "Skill name") {
            viewState.setError(SkillError.validationFailed(validationError))
            return
        }

        Task {
            await withLoading {
                try await self.coreDataService.performInBackgroundAndSave { context in
                    // Use the section directly

                    // Create Skill using the new subclass
                    let skill = Skill(context: context)
                    skill.id = UUID()
                    skill.name = name
                    skill.difficulty = difficulty
                    skill.isSequence = isSequence
                    skill.isSpecialized = false
                    skill.sequenceSkills = sequenceSkills

                    // We need to fetch the section in the background context
                    if let sectionInContext = context.object(with: section.objectID) as? Section {
                        skill.section = sectionInContext
                        sectionInContext.addToSkills(skill)
                    }

                    // Assign category if provided
                    if let categoryName = categoryName,
                        let category = self.getCategory(by: categoryName),
                        let categoryInContext = context.object(with: category.objectID)
                            as? SkillCategory
                    {
                        skill.category = categoryInContext
                    }

                    // Auto-inherit stunt groups from section siblings for stunt/toss skills
                    let assignmentService = SkillStuntAssignmentService(context: context)
                    if assignmentService.isStuntOrTossSkill(name) {
                        assignmentService.propagateStuntGroupsWithinSection(for: skill)
                    }

                    return skill
                }
            }
        }
    }

    // MARK: - Athlete Assignment
    // Assignment methods moved to SkillViewModel+Assignment.swift

    // MARK: - Classification Helpers

    @objc private func officialSkillsDidUpdate() {
        // Reset cache and re-initialize
        cacheInitialized = false
        cacheInitializing = false
        stuntSkillCache.removeAll()
        tossSkillCache.removeAll()
        initializeCacheIfNeeded()
    }

    private func initializeCacheIfNeeded() {
        Task { [weak self] in
            // Check if data is ready asynchronously
            guard let self = self, !cacheInitialized, !cacheInitializing,
                await OfficialSkillsData.shared.isDataReady
            else {
                return
            }

            cacheInitializing = true
            cacheError = nil

            // Use async method to get skills
            do {
                let allSkills = try await OfficialSkillsData.shared.getAllSkills()

                // Process on background thread, then update on main actor
                let stuntSkills = Set(
                    allSkills.filter { OfficialSkillsData.shared.isStuntSkill($0) }.map {
                        $0.name
                    })
                let tossSkills = Set(
                    allSkills.filter { OfficialSkillsData.shared.isTossSkill($0) }.map {
                        $0.name
                    })

                await MainActor.run {
                    self.stuntSkillCache = stuntSkills
                    self.tossSkillCache = tossSkills
                    self.cacheInitialized = true
                    self.cacheInitializing = false
                }
            } catch {
                await MainActor.run {
                    self.cacheError = SkillError.cacheInitializationFailed(error)
                    self.cacheInitializing = false
                }
            }
        }
    }

    func isStuntSkill(_ skillName: String) -> Bool {
        // initializeCacheIfNeeded() is called by the initializer and notification
        // If cache is not ready yet or has error, return false (safe default)
        guard cacheInitialized && cacheError == nil else { return false }
        return stuntSkillCache.contains(skillName)
    }

    func isTossSkill(_ skillName: String) -> Bool {
        // initializeCacheIfNeeded() is called by the initializer and notification
        // If cache is not ready yet or has error, return false (safe default)
        guard cacheInitialized && cacheError == nil else { return false }
        return tossSkillCache.contains(skillName)
    }

    // MARK: - Skill Classification by Core Data Category

    /// Check if a skill is a stunt skill based on its Core Data category
    func isStuntSkillByCategory(_ skill: Skill) -> Bool {
        guard let category = skill.category,
            let categoryName = category.value(forKey: "name") as? String
        else {
            return false
        }
        return categoryName == "Stunt" || categoryName == "Stunts"
    }

    /// Check if a skill is a toss skill based on its Core Data category
    func isTossSkillByCategory(_ skill: Skill) -> Bool {
        guard let category = skill.category,
            let categoryName = category.value(forKey: "name") as? String
        else {
            return false
        }
        return categoryName == "Toss" || categoryName == "Tosses"
    }

    /// Check if a skill is a stunt/toss skill using both cache and Core Data metadata plus heuristics
    func isStuntOrTossSkill(_ skill: Skill) -> Bool {
        // IMPORTANT: First check if this is a jump skill - jumps should never be classified as stunts
        if let skillName = skill.name {
            if OfficialSkillsData.shared.isJumpSkillName(skillName) {
                // Unless explicitly marked as a toss/stunt (e.g., "Toss Jump")
                let lowerName = skillName.lowercased()
                if !lowerName.contains("toss") && !lowerName.contains("stunt")
                    && !lowerName.contains("throw")
                {
                    return false
                }
            }
        }

        // 1. Check Cache (Fastest and most reliable for official skills)
        if let skillName = skill.name {
            if isStuntSkill(skillName) || isTossSkill(skillName) {
                return true
            }
        }

        // 2. Check Core Data category (User assigned category)
        if let category = skill.category,
            let categoryName = category.value(forKey: "name") as? String
        {
            // Explicitly exclude Jumps/Tumbling based on category to prevent section-based false positives
            let lowerCat = categoryName.lowercased()
            if (lowerCat.contains("jump") || lowerCat.contains("tumbling"))
                && !lowerCat.contains("toss")
                && !lowerCat.contains("stunt")
                && !lowerCat.contains("pyramid")
            {
                return false
            }

            if SkillCategoryConstants.isStuntCategory(categoryName)
                || SkillCategoryConstants.isTossCategory(categoryName)
            {
                return true
            }
        }

        // 3. Check Section Name (Contextual)
        let section = skill.sectionName?.lowercased() ?? ""
        if section.contains("stunt") || section.contains("pyramid") || section.contains("toss") {
            return true
        }

        // 4. Heuristics & Exclusions (Fallback for manually entered/uncategorized skills)
        let name = skill.name ?? ""
        let lowerName = name.lowercased()

        // Positive Heuristic Check: Trust explicit stunt keywords over ambiguous tumbling keywords
        if OfficialSkillsData.shared.isStuntSkillName(name)
            || OfficialSkillsData.shared.isTossSkillName(name)
        {
            return true
        }

        // Explicitly exclude known non-stunt skills to prevent false positives in name heuristics
        let localJumpKeywords = ["jump", "toe", "touch", "pike", "straddle", "herkie", "hurdler"]
        let localTumblingKeywords = [
            "handspring", "back", "front", "roundoff", "cartwheel", "walkover", "tuck", "layout",
            "full", "double", "triple", "running",
        ]

        // Exclude Jumps (unless they explicitly say Toss/Stunt/Throw)
        let isJump = localJumpKeywords.contains { lowerName.contains($0) }
        if isJump {
            if !lowerName.contains("toss") && !lowerName.contains("stunt")
                && !lowerName.contains("throw")
            {
                return false
            }
        }

        // Exclude Tumbling (unless they explicitly say Basket/Toss/Stunt)
        let isTumbling = localTumblingKeywords.contains { lowerName.contains($0) }
        if isTumbling {
            if !lowerName.contains("basket") && !lowerName.contains("toss")
                && !lowerName.contains("stunt")
            {
                return false
            }
        }

        // Use name heuristics for manually entered skills
        if OfficialSkillsData.shared.isStuntSkillName(name)
            || OfficialSkillsData.shared.isTossSkillName(name)
        {
            return true
        }

        return false
    }

    // Athlete and Stunt Group assignment methods moved to SkillViewModel+Assignment.swift

    // MARK: - Official Skills

    // Official skills methods moved to SkillViewModel+Official.swift

    // MARK: - Skill Updates

    func updateSkill(
        _ skill: Skill,
        name: String,
        difficulty: String,
        context: NSManagedObjectContext,
        isNameCustomized: Bool = false
    ) {
        // Basic validation
        if let validationError = ValidationUtils.validateNotEmpty(name, fieldName: "Skill name") {
            viewState.setError(SkillError.validationFailed(validationError))
            return
        }

        Task { [weak self] in
            guard let self else { return }
            await withLoading {
                _ = try await self.coreDataService.performInBackgroundAndSave {
                    [weak self] context in
                    guard let self,
                        let skillInContext = context.object(with: skill.objectID) as? Skill
                    else {
                        return false
                    }

                    // Use typed property access for better type safety
                    skillInContext.difficulty = difficulty

                    if isNameCustomized {
                        skillInContext.name = name
                    } else {
                        skillInContext.name = self.getDefaultNameForDifficulty(difficulty)
                    }

                    return true
                }
            }
        }
    }

    func replaceSkill(
        _ skill: Skill, with officialSkill: [String: Any], context: NSManagedObjectContext
    ) {
        Task { [weak self] in
            guard let self else { return }
            await withLoading {
                _ = try await self.coreDataService.performInBackgroundAndSave { context in
                    guard let skillInContext = context.object(with: skill.objectID) as? Skill else {
                        return false
                    }

                    // Use typed property access for better type safety
                    skillInContext.name = officialSkill["name"] as? String
                    skillInContext.difficulty = officialSkill["difficulty"] as? String
                    skillInContext.isSequence = officialSkill["isSequence"] as? Bool ?? false
                    skillInContext.sequenceSkills = officialSkill["sequenceSkills"] as? String

                    if let categoryName = officialSkill["category"] as? String {
                        let request: NSFetchRequest<SkillCategory> = SkillCategory.fetchRequest()
                        request.predicate = NSPredicate(format: "name == %@", categoryName)
                        if let category = try? context.fetch(request).first {
                            skillInContext.category = category
                        }
                    }

                    return true
                }
            }
        }
    }

    // MARK: - Helper Methods

    func getSequenceSkillCounts(for skill: Skill) -> [String: Int] {
        guard skill.isSequence,
            let sequenceSkills = skill.sequenceSkills
        else { return [:] }
        return parseSequenceSkills(sequenceSkills)
    }

    /// Get the total number of skill instances (athletes assigned to skills)
    func getTotalSkillInstances(for skills: [Skill]) -> Int {
        skills.reduce(0) { total, skill in
            let athletes = skill.athletes
            return total + (athletes?.count ?? 0)
        }
    }

    /// Get the number of skill instances for a single skill
    func getSkillInstances(for skill: Skill) -> Int {
        let athletes = skill.athletes
        return athletes?.count ?? 0
    }

    private func parseSequenceSkills(_ sequenceSkills: String) -> [String: Int] {
        // Parse sequence skills string and return counts
        // This is a simplified implementation
        let skills = sequenceSkills.components(separatedBy: ",")
        var counts: [String: Int] = [:]

        for skill in skills {
            let trimmedSkill = skill.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmedSkill.isEmpty {
                counts[trimmedSkill, default: 0] += 1
            }
        }

        return counts
    }

    private func getDefaultNameForDifficulty(_ difficulty: String) -> String {
        switch difficulty {
        case "Level Appropriate":
            return "Basic Skill"
        case "Advanced Level Appropriate":
            return "Advanced Skill"
        case "Elite Level Appropriate":
            return "Elite Skill"
        default:
            return "Custom Skill"
        }
    }
    // MARK: - Official Skills Helpers
    // Helper accessors moved to SkillViewModel+Official.swift

    // MARK: - Category Management

    /// Get skills for a specific category
    func getSkillsForCategory(_ category: SkillCategory) -> [Skill] {
        let request: NSFetchRequest<Skill> = Skill.fetchRequest()
        request.predicate = NSPredicate(format: "category == %@", category)
        return (try? viewContext.fetch(request)) ?? []
    }

    /// Get categories for a routine
    func getCategoriesForRoutine(_ routine: Routine) -> [SkillCategory] {
        guard let categories = routine.categories else { return [] }
        return categories.allObjects as? [SkillCategory] ?? []
    }

    /// Get categories for a section
    func getCategoriesForSection(_ section: Section) -> [SkillCategory] {
        guard let categories = section.categories else { return [] }
        return categories.allObjects as? [SkillCategory] ?? []
    }

    // Category assignment methods moved to SkillViewModel+Assignment.swift

    // MARK: - Private Helpers (Background Work)

    // MARK: - Data Validation and Integrity
    // Assignment notification method moved to SkillViewModel+Assignment.swift

    // MARK: - Error Handling
    // Error handling is now provided by BaseViewModel
}
