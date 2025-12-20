import Combine
import CoreData
import Foundation
import SwiftUI

@MainActor
final class StuntsTabViewModel: NSObject, ObservableObject,
    @preconcurrency NSFetchedResultsControllerDelegate
{

    // Provide sheet options formerly defined elsewhere
    enum SheetType: Identifiable {
        case addStuntGroup
        case addStuntSkill
        case addSection
        case manageSkillAssignments(Skill)
        case addSkillForSection(sectionOrder: Int16)

        var id: String {
            switch self {
            case .addStuntGroup: return "addStuntGroup"
            case .addStuntSkill: return "addStuntSkill"
            case .addSection: return "addSection"
            case .manageSkillAssignments(let skill):
                return "manageSkillAssignments-\(skill.objectID)"
            case .addSkillForSection(let sectionOrder): return "addSkillForSection-\(sectionOrder)"
            }
        }
    }

    // MARK: - Published Properties
    @Published var selectedView: StuntViewMode = .sections
    @Published var activeSheet: SheetType?
    @Published var errorMessage: String?

    // Data properties
    @Published var stuntSkills: [Skill] = []
    @Published var tossSkills: [Skill] = []
    @Published var sections: [(name: String, skills: [Skill])] = []
    @Published var stuntGroups: [StuntGroup] = []
    // Sequence skills are represented by Skill where isSequence == true
    @Published var sequences: [Skill] = []

    // MARK: - Dependencies
    let team: Team
    let routine: Routine?
    private let viewContext: NSManagedObjectContext
    private let skillViewModel: SkillViewModelProtocol
    private let stuntGroupViewModel: StuntGroupViewModel
    private let skillStuntAssignmentService: SkillStuntAssignmentService
    private let coreDataService: BaseCoreDataService

    // MARK: - FRCs
    private var skillsFRC: NSFetchedResultsController<Skill>!
    var stuntGroupsFRC: NSFetchedResultsController<StuntGroup>!  // Made internal for testability
    private var stuntSequencesFRC: NSFetchedResultsController<Skill>!

    // MARK: - Initialization
    init(
        team: Team,
        routine: Routine?,
        viewContext: NSManagedObjectContext,
        skillViewModel: SkillViewModelProtocol,
        stuntGroupViewModel: StuntGroupViewModel,
        coreDataService: BaseCoreDataService? = nil
    ) {
        self.team = team
        self.routine = routine
        self.viewContext = viewContext
        self.skillViewModel = skillViewModel
        self.stuntGroupViewModel = stuntGroupViewModel
        self.skillStuntAssignmentService = SkillStuntAssignmentService(context: viewContext)
        self.coreDataService = coreDataService ?? BaseCoreDataService(context: viewContext)
        super.init()
        
        // #region agent log
        let logPath = "/Users/ianrichardson/Projects/CheerCenter/.cursor/debug.log"
        let contextDesc = "\(ObjectIdentifier(viewContext))"
        let hasRoutine = routine != nil
        let logEntry = "{\"location\":\"StuntsTabViewModel.swift:init\",\"message\":\"StuntsTabViewModel initialized\",\"data\":{\"contextId\":\"\(contextDesc)\",\"hasRoutine\":\(hasRoutine),\"teamName\":\"\(team.name ?? "unknown")\"},\"timestamp\":\(Date().timeIntervalSince1970 * 1000),\"sessionId\":\"debug-session\",\"hypothesisId\":\"H4\"}\n"
        if let data = logEntry.data(using: .utf8), let handle = FileHandle(forWritingAtPath: logPath) { handle.seekToEndOfFile(); handle.write(data); handle.closeFile() } else { FileManager.default.createFile(atPath: logPath, contents: logEntry.data(using: .utf8), attributes: nil) }
        // #endregion

        if routine != nil {
            initializeFRCs()
        }
    }

    private func initializeFRCs() {
        guard let routine = routine else { return }

        // Skills FRC
        let skillsRequest: NSFetchRequest<Skill> = Skill.fetchRequest()
        skillsRequest.predicate = NSPredicate(format: "routine == %@", routine)
        skillsRequest.sortDescriptors = [
            NSSortDescriptor(keyPath: \Skill.sectionOrder, ascending: true),
            NSSortDescriptor(keyPath: \Skill.name, ascending: true),
        ]
        skillsFRC = NSFetchedResultsController<Skill>(
            fetchRequest: skillsRequest, managedObjectContext: viewContext, sectionNameKeyPath: nil,
            cacheName: nil)
        skillsFRC.delegate = self

        // Stunt Groups FRC
        let groupsRequest: NSFetchRequest<StuntGroup> = StuntGroup.fetchRequest()
        groupsRequest.predicate = NSPredicate(format: "team == %@", team)
        groupsRequest.propertiesToFetch = ["name", "id"]  // Fetch only what's needed
        groupsRequest.fetchBatchSize = 20  // Enable batch fetching
        groupsRequest.sortDescriptors = [
            NSSortDescriptor(keyPath: \StuntGroup.name, ascending: true)
        ]
        stuntGroupsFRC = NSFetchedResultsController<StuntGroup>(
            fetchRequest: groupsRequest, managedObjectContext: viewContext, sectionNameKeyPath: nil,
            cacheName: nil)
        stuntGroupsFRC.delegate = self

        // Sequence skills FRC (skills flagged as sequences)
        let sequencesRequest: NSFetchRequest<Skill> = Skill.fetchRequest()
        sequencesRequest.predicate = NSPredicate(
            format: "routine == %@ AND isSequence == YES", routine)
        sequencesRequest.sortDescriptors = [NSSortDescriptor(key: "name", ascending: true)]
        stuntSequencesFRC = NSFetchedResultsController<Skill>(
            fetchRequest: sequencesRequest, managedObjectContext: viewContext,
            sectionNameKeyPath: nil, cacheName: nil)
        stuntSequencesFRC.delegate = self

        // Start observing changes by performing initial fetch
        do {
            try skillsFRC.performFetch()
            try stuntGroupsFRC.performFetch()
            try stuntSequencesFRC.performFetch()

            // Process initial data
            processFetchedSkills(skillsFRC.fetchedObjects ?? [])
            processFetchedStuntGroups(stuntGroupsFRC.fetchedObjects ?? [])
            processFetchedStuntSequences(stuntSequencesFRC.fetchedObjects ?? [])
        } catch {
            self.errorMessage =
                "Error performing initial fetch in StuntsTabViewModel: \(error.localizedDescription)"
        }
    }

    // MARK: - Data Fetching

    func fetchData() {
        guard routine != nil else {
            self.errorMessage = "No routine exists for this team."
            return
        }

        do {
            try skillsFRC.performFetch()
            try stuntGroupsFRC.performFetch()
            try stuntSequencesFRC.performFetch()  // Fetch new entities

            processFetchedSkills(skillsFRC.fetchedObjects ?? [])
            processFetchedStuntGroups(stuntGroupsFRC.fetchedObjects ?? [])
            processFetchedStuntSequences(stuntSequencesFRC.fetchedObjects ?? [])

        } catch {
            self.errorMessage = "Failed to load stunts data: \(error.localizedDescription)"
        }
    }

    // MARK: - Data Processing

    private func processFetchedSkills(_ skills: [Skill]) {
        // #region agent log
        let logPath = "/Users/ianrichardson/Projects/CheerCenter/.cursor/debug.log"
        let skillNames = skills.prefix(5).compactMap { $0.name }.joined(separator: ",")
        let logEntry = "{\"location\":\"StuntsTabViewModel.swift:processFetchedSkills\",\"message\":\"Processing skills\",\"data\":{\"totalSkills\":\(skills.count),\"sampleNames\":\"\(skillNames)\"},\"timestamp\":\(Date().timeIntervalSince1970 * 1000),\"sessionId\":\"debug-session\",\"hypothesisId\":\"H5\"}\n"
        if let data = logEntry.data(using: .utf8), let handle = FileHandle(forWritingAtPath: logPath) { handle.seekToEndOfFile(); handle.write(data); handle.closeFile() } else { FileManager.default.createFile(atPath: logPath, contents: logEntry.data(using: .utf8), attributes: nil) }
        // #endregion
        // Filter out child skills and sequences from regular skill lists
        let topLevelSkills = skills.filter { skill in
            skill.parentSequence == nil && !skill.isSequence
        }

        // Categorize top-level skills into stunts and tosses
        stuntSkills = topLevelSkills.filter { skill in
            skillViewModel.isStuntOrTossSkill(skill)
                && !skillViewModel.isTossSkill(skill.name ?? "")
        }
        tossSkills = topLevelSkills.filter { skill in
            skillViewModel.isTossSkill(skill.name ?? "")
        }

        // Group all top-level skills by sectionOrder (numbered sections to match RoutineTab)
        let allSkills = stuntSkills + tossSkills
        let groupedBySection = Dictionary(
            grouping: allSkills,
            by: { skill in
                skill.sectionOrder
            })

        // Convert to named sections format with "Section X" naming to match RoutineTab
        self.sections = groupedBySection.map { (sectionOrder, skills) in
            let sectionName = "Section \(sectionOrder)"
            return (name: sectionName, skills: skills.sorted(by: { ($0.name ?? "") < ($1.name ?? "") }))
        }.sorted(by: { lhs, rhs in
            // Extract section number for proper numeric sorting
            let lhsOrder = lhs.skills.first?.sectionOrder ?? 0
            let rhsOrder = rhs.skills.first?.sectionOrder ?? 0
            return lhsOrder < rhsOrder
        })
    }

    private func processFetchedStuntGroups(_ groups: [StuntGroup]) {
        self.stuntGroups = groups
    }

    private func processFetchedStuntSequences(_ sequences: [Skill]) {
        self.sequences = sequences
        updateSuggestedSequences()
    }

    // MARK: - Smart Suggestions

    @Published var suggestedSequences: [(sectionName: String, skills: [Skill])] = []

    private func updateSuggestedSequences() {
        // Find sections that have multiple stunt/pyramid skills but no sequence
        // This is a heuristic: if a section has > 1 stunt skill and they are not in a sequence, suggest grouping them.

        let allStuntSkills = stuntSkills + tossSkills  // These are already filtered to be top-level (no parent sequence)

        let skillsBySection = Dictionary(grouping: allStuntSkills) {
            $0.sectionName ?? "Unassigned"
        }

        var suggestions: [(sectionName: String, skills: [Skill])] = []

        for (sectionName, skills) in skillsBySection {
            // Filter out "Unassigned" or empty sections
            guard sectionName != "Unassigned" else { continue }

            // If there are 2 or more skills in this section, suggest a sequence
            if skills.count >= 2 {
                // Check if there's already a sequence for this section?
                // The user might want multiple sequences per section, so we just suggest based on loose skills.
                // However, if there is ALREADY a sequence in this section, maybe we shouldn't suggest another one unless there are many loose skills?
                // For now, simple logic: if > 1 loose skill, suggest.

                let sortedSkills = skills.sorted { $0.sectionOrder < $1.sectionOrder }
                suggestions.append((sectionName: sectionName, skills: sortedSkills))
            }
        }

        self.suggestedSequences = suggestions.sorted { $0.sectionName < $1.sectionName }
    }

    func createSequenceFromSuggestion(sectionName: String, skills: [Skill]) {
        Task {
            await createSmartSequence(
                name: "\(sectionName) Sequence",
                sectionName: sectionName,
                skillsToInclude: skills
            )
        }
    }

    func createSmartSequence(name: String, sectionName: String, skillsToInclude: [Skill]) async {
        do {
            _ = try await coreDataService.performInBackgroundAndSave { context in
                guard
                    let routineInContext = try? context.existingObject(with: self.routine!.objectID)
                        as? Routine
                else { return }

                // 1. Create Sequence Skill
                let sequence = Skill(context: context)
                sequence.id = UUID()
                sequence.name = name
                sequence.sectionName = sectionName
                sequence.isSequence = true
                sequence.routine = routineInContext
                // Set required default values to pass validation
                sequence.difficulty = "Level Appropriate"  // Default difficulty
                sequence.isSpecialized = false  // Default specialized flag

                // Set order to be the minimum of the included skills, or at the end
                if !skillsToInclude.isEmpty {
                    sequence.sectionOrder = skillsToInclude.map { $0.sectionOrder }.min() ?? 0
                } else {
                    // If no skills included, put at the end of the section
                    let request: NSFetchRequest<Skill> = Skill.fetchRequest()
                    request.predicate = NSPredicate(
                        format: "routine == %@ AND sectionName == %@", routineInContext, sectionName)
                    let count = (try? context.count(for: request)) ?? 0
                    sequence.sectionOrder = Int16(count)
                }

                // 2. Move skills into sequence
                for (index, skill) in skillsToInclude.enumerated() {
                    guard
                        let skillInContext = try? context.existingObject(with: skill.objectID) as? Skill
                    else { continue }
                    skillInContext.parentSequence = sequence
                    skillInContext.sectionOrder = Int16(index)  // Re-order inside sequence
                    skillInContext.sectionName = sectionName  // Ensure section name matches
                }
            }
        } catch {
             AppLogger.error("Failed to create smart sequence: \(error)", category: .coreData)
        }
    }

    // MARK: - NSFetchedResultsControllerDelegate

    func controllerDidChangeContent(_ controller: NSFetchedResultsController<NSFetchRequestResult>)
    {
        // #region agent log
        let logPath = "/Users/ianrichardson/Projects/CheerCenter/.cursor/debug.log"
        let entityName = controller.fetchRequest.entityName ?? "unknown"
        let skillCount = skillsFRC?.fetchedObjects?.count ?? -1
        let groupCount = stuntGroupsFRC?.fetchedObjects?.count ?? -1
        let logEntry = "{\"location\":\"StuntsTabViewModel.swift:controllerDidChangeContent\",\"message\":\"FRC delegate triggered\",\"data\":{\"controller\":\"\(entityName)\",\"skillCount\":\(skillCount),\"groupCount\":\(groupCount)},\"timestamp\":\(Date().timeIntervalSince1970 * 1000),\"sessionId\":\"debug-session\",\"hypothesisId\":\"H2\"}\n"
        if let data = logEntry.data(using: .utf8), let handle = FileHandle(forWritingAtPath: logPath) { handle.seekToEndOfFile(); handle.write(data); handle.closeFile() } else { FileManager.default.createFile(atPath: logPath, contents: logEntry.data(using: .utf8), attributes: nil) }
        // #endregion
        // When any of the FRCs detect a change, re-run the main fetch function.
        // This is the simplest and most robust way to keep all data sources in sync.
        fetchData()
    }

    // MARK: - Stunt Group Assignment Logic

}

// MARK: - Data Mutation
extension StuntsTabViewModel {

    func moveSkill(from source: IndexSet, to destination: Int, in sequence: Skill) async {
        do {
            _ = try await coreDataService.performInBackgroundAndSave { context in
                guard
                    let sequenceInContext = try? context.existingObject(with: sequence.objectID)
                        as? Skill
                else {
                    throw NSError(
                        domain: "StuntsTab", code: 1,
                        userInfo: [NSLocalizedDescriptionKey: "Sequence not found"])
                }

                // Get child skills sorted by current sectionOrder
                guard let childSkillsSet = sequenceInContext.childSkills as? Set<Skill> else { return }
                var childSkills = Array(childSkillsSet).sorted { skill1, skill2 in
                    if skill1.sectionOrder != skill2.sectionOrder {
                        return skill1.sectionOrder < skill2.sectionOrder
                    }
                    return (skill1.name ?? "") < (skill2.name ?? "")
                }

                // Move items from source to destination
                childSkills.move(fromOffsets: source, toOffset: destination)

                // Update sectionOrder for all child skills to reflect new order
                for (index, skill) in childSkills.enumerated() {
                    guard
                        let skillInContext = try? context.existingObject(with: skill.objectID) as? Skill
                    else { continue }
                    skillInContext.sectionOrder = Int16(index)
                }
            }
        } catch {
             self.errorMessage = "Failed to move skill: \(error.localizedDescription)"
        }
    }

    func deleteSkill(at offsets: IndexSet, from sequence: Skill) async {
        do {
            _ = try await coreDataService.performInBackgroundAndSave { context in
                guard
                    let sequenceInContext = try? context.existingObject(with: sequence.objectID)
                        as? Skill
                else {
                    throw NSError(
                        domain: "StuntsTab", code: 2,
                        userInfo: [NSLocalizedDescriptionKey: "Sequence not found"])
                }

                // Get child skills sorted by sectionOrder
                guard let childSkillsSet = sequenceInContext.childSkills as? Set<Skill> else {
                    return
                }
                let childSkills = Array(childSkillsSet).sorted { skill1, skill2 in
                    if skill1.sectionOrder != skill2.sectionOrder {
                        return skill1.sectionOrder < skill2.sectionOrder
                    }
                    return (skill1.name ?? "") < (skill2.name ?? "")
                }

                // Delete skills at specified offsets
                for index in offsets {
                    guard index < childSkills.count else { continue }
                    let skillToDelete = childSkills[index]
                    context.delete(skillToDelete)
                }
            }
            
            // Post notification to trigger UI refresh (on MainActor by BaseCoreDataService usually, but here explicit)
            NotificationCenter.default.post(
                name: .skillAssignmentChanged,
                object: nil
            )
        } catch {
            AppLogger.error(
                "Failed to delete skill from sequence: \(error.localizedDescription)",
                category: .coreData)
        }
    }

    func deleteSequence(_ sequence: Skill) async {
        do {
            _ = try await coreDataService.performInBackgroundAndSave { context in
                let sequenceInContext = try context.existingObject(with: sequence.objectID)
                context.delete(sequenceInContext)
            }
            
            NotificationCenter.default.post(
                name: .skillAssignmentChanged,
                object: nil
            )
        } catch {
            AppLogger.error(
                "Failed to delete sequence: \(error.localizedDescription)", category: .coreData)
        }
    }

    func toggleGroupAssignment(for group: StuntGroup, skill: Skill) async {
        do {
            _ = try await coreDataService.performInBackgroundAndSave { [weak self] context in
                guard self != nil else { return }

                guard let skillInContext = try? context.existingObject(with: skill.objectID) as? Skill,
                    let groupInContext = try? context.existingObject(with: group.objectID)
                        as? StuntGroup
                else { return }

                // Use the shared service for assignment logic
                // We need to create a new service instance for the background context
                let backgroundService = SkillStuntAssignmentService(context: context)
                backgroundService.toggleStuntGroupAssignment(
                    group: groupInContext, skill: skillInContext)
            }
        } catch {
             DispatchQueue.main.async {
                self.errorMessage = "Failed to toggle assignment: \(error.localizedDescription)"
            }
        }
    }
}
