import CoreData
import Foundation

/// Composition root service for comprehensive skill management
/// Delegates to specialized services for focused responsibilities:
/// - SkillCRUDService: Basic CRUD operations for skills
/// - SkillSectionService: Section management and organization
/// - SkillStuntAssignmentService: Stunt group assignment logic
class SkillManagementService: BaseCoreDataService {
    // MARK: - Service Dependencies

    private lazy var crudService = SkillCRUDService(context: context)
    private lazy var sectionService = SkillSectionService(context: context)
    private lazy var stuntAssignmentService = SkillStuntAssignmentService(context: context)

    // MARK: - Initialization

    override init(context: NSManagedObjectContext) {
        super.init(context: context)
    }

    // Convenience initializer for production use (avoids triggering PersistenceController during tests)
    convenience init() {
        // Only access PersistenceController.shared when not in test mode
        guard !TestConfig.kIsRunningTests else {
            fatalError(
                "SkillManagementService convenience initializer should not be used during tests. Use init(context:) instead."
            )
        }
        self.init(context: PersistenceController.shared.container.viewContext)
    }

    // MARK: - Skill CRUD Operations (Delegated to SkillCRUDService)

    /// Add a skill to a routine with section metadata
    func addSkill(
        to routine: Routine, name: String, difficulty: String, sectionName: String,
        sectionNumber: Int16, isSequence: Bool = false, sequenceSkills: String? = nil,
        categoryName: String? = nil
    ) -> Skill? {
        crudService.addSkill(
            to: routine,
            name: name,
            difficulty: difficulty,
            sectionName: sectionName,
            sectionNumber: sectionNumber,
            isSequence: isSequence,
            sequenceSkills: sequenceSkills,
            categoryName: categoryName
        )
    }

    /// Delete a skill
    func deleteSkill(_ skill: Skill) {
        crudService.deleteSkill(skill)
    }

    /// Update basic skill properties
    func updateSkill(
        _ skill: Skill, name: String? = nil, difficulty: String? = nil, sectionName: String? = nil,
        sectionNumber: Int16? = nil, categoryName: String? = nil
    ) {
        crudService.updateSkill(
            skill, name: name, difficulty: difficulty, sectionName: sectionName,
            sectionNumber: sectionNumber, categoryName: categoryName)
    }

    /// Move a skill to a different section
    func moveSkill(_ skill: Skill, toSection sectionName: String) {
        crudService.updateSkill(skill, sectionName: sectionName)
    }

    /// Move a skill to a different section by section number
    func moveSkill(_ skill: Skill, toSectionNumber sectionNumber: Int16) {
        crudService.updateSkill(skill, sectionNumber: sectionNumber)
    }

    /// Get skills for a specific routine
    func getSkills(for routine: Routine) -> [Skill] {
        crudService.getSkills(for: routine)
    }

    /// Get skills for a specific section
    func getSkills(for sectionName: String, in routine: Routine) -> [Skill] {
        crudService.getSkills(for: sectionName, in: routine)
    }

    // MARK: - Section Management (Delegated to SkillSectionService)

    /// Get all unique section names for a routine
    func getSectionNames(for routine: Routine) -> [String] {
        sectionService.getSectionNames(for: routine)
    }

    /// Get section statistics for a routine
    func getSectionStatistics(for routine: Routine) -> [String: SectionStats] {
        sectionService.getSectionStatistics(for: routine)
    }

    /// Check if a section name is available (not already used)
    func isSectionNameAvailable(_ name: String, in routine: Routine) -> Bool {
        sectionService.isSectionNameAvailable(name, in: routine)
    }

    /// Get the next available section order
    func getNextSectionOrder(for routine: Routine) -> Int16 {
        sectionService.getNextSectionOrder(for: routine)
    }

    /// Rename a section by updating all skills in that section
    func renameSection(from oldName: String, to newName: String, in routine: Routine) {
        sectionService.renameSection(from: oldName, to: newName, in: routine)
    }

    /// Delete a section by removing all skills in that section
    func deleteSection(named sectionName: String, in routine: Routine) {
        sectionService.deleteSection(named: sectionName, in: routine)
    }

    /// Reorder sections by updating sectionOrder values
    func reorderSections(in routine: Routine, newOrder: [String]) {
        sectionService.reorderSections(in: routine, newOrder: newOrder)
    }

    /// Get common section names for new routines
    static let commonSections = SkillSectionService.commonSections

    // MARK: - Stunt Group Assignment (Delegated to SkillStuntAssignmentService)

    /// Assign stunt groups to all existing stunt/toss skills in a routine that don't have them
    func assignStuntGroupsToExistingSkills(in routine: Routine) {
        stuntAssignmentService.assignStuntGroupsToExistingSkills(in: routine)
    }

    /// Ensure each stunt group performs exactly one skill (remove duplicates if any)
    func ensureOneSkillPerGroup(in routine: Routine) {
        stuntAssignmentService.ensureOneSkillPerGroup(in: routine)
    }

    /// Get all stunt groups for a team
    func getStuntGroups(for team: Team) -> [StuntGroup] {
        stuntAssignmentService.getStuntGroups(for: team)
    }

    /// Get available stunt groups (not assigned to any skills)
    func getAvailableStuntGroups(for team: Team) -> [StuntGroup] {
        stuntAssignmentService.getAvailableStuntGroups(for: team)
    }

    /// Get stunt groups assigned to a skill
    func getStuntGroups(for skill: Skill) -> [StuntGroup] {
        stuntAssignmentService.getStuntGroups(for: skill)
    }
}
