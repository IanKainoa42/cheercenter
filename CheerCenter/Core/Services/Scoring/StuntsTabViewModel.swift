import CoreData
import Combine
import SwiftUI
import Foundation

/// Enum to represent the active sheet, ensuring only one can be shown at a time.
enum StuntsTabSheet: Identifiable {
    case addStuntGroup
    case addStuntSkill
    case addSection
    case addSkillForSection(String)

    var id: String {
        switch self {
        case .addStuntGroup: return "addStuntGroup"
        case .addStuntSkill: return "addStuntSkill"
        case .addSection: return "addSection"
        case .addSkillForSection(let name): return "addSkillForSection-\(name)"
        }
    }
}

@MainActor
class StuntsTabViewModel: NSObject, ObservableObject, @preconcurrency NSFetchedResultsControllerDelegate {
    // MARK: - Published Properties for View
    @Published var stuntGroups: [StuntGroup] = []
    @Published var stuntSkills: [Skill] = []
    @Published var tossSkills: [Skill] = []
    @Published var sections: [StuntsTabViewModel.SectionDisplayData] = []
    
    @Published var selectedView: StuntViewMode = .groups
    @Published var activeSheet: StuntsTabSheet?
    @Published var errorMessage: String?

    // MARK: - Dependencies
    private let team: Team
    let routine: Routine?
    let viewContext: NSManagedObjectContext
    let skillViewModel: SkillViewModel
    let stuntGroupViewModel: StuntGroupViewModel

    // MARK: - NSFetchedResultsControllers
    var stuntGroupsFRC: NSFetchedResultsController<StuntGroup>
    var routineSkillsFRC: NSFetchedResultsController<Skill>

    init(
        team: Team,
        routine: Routine?,
        viewContext: NSManagedObjectContext,
        skillViewModel: SkillViewModel,
        stuntGroupViewModel: StuntGroupViewModel // and testability.
    ) {
        self.team = team
        self.routine = routine
        self.viewContext = viewContext
        self.skillViewModel = skillViewModel
        self.stuntGroupViewModel = stuntGroupViewModel

        // FRC for StuntGroups
        let stuntGroupRequest = StuntGroup.fetchRequest()
        stuntGroupRequest.sortDescriptors = [NSSortDescriptor(keyPath: \StuntGroup.name, ascending: true)]
        stuntGroupRequest.predicate = NSPredicate(format: "team == %@", team)
        stuntGroupsFRC = NSFetchedResultsController(
            fetchRequest: stuntGroupRequest,
            managedObjectContext: viewContext,
            sectionNameKeyPath: nil,
            cacheName: nil
        )

        // FRC for Routine Skills
        let routineSkillsRequest = Skill.fetchRequest()
        if let routine = team.routine {
            routineSkillsRequest.sortDescriptors = [
                NSSortDescriptor(key: "sectionOrder", ascending: true),
                NSSortDescriptor(key: "name", ascending: true),
            ]
            routineSkillsRequest.predicate = NSPredicate(format: "routine == %@", routine)
        } else {
            routineSkillsRequest.predicate = NSPredicate(value: false) // Fetch nothing if no routine
        }
        routineSkillsFRC = NSFetchedResultsController(
            fetchRequest: routineSkillsRequest,
            managedObjectContext: viewContext,
            sectionNameKeyPath: nil,
            cacheName: nil
        )

        super.init()

        // Set delegates
        stuntGroupsFRC.delegate = self
        routineSkillsFRC.delegate = self

        // Perform initial fetch
        fetchData()
    }

    func fetchData() {
        do {
            try stuntGroupsFRC.performFetch()
            self.stuntGroups = stuntGroupsFRC.fetchedObjects ?? []

            try routineSkillsFRC.performFetch()
            processFetchedSkills()
            
            // Clear any previous errors on a successful fetch
            self.errorMessage = nil
        } catch {
            let fetchError = error as NSError
            print("Failed to fetch data for StuntsTabViewModel: \(fetchError), \(fetchError.userInfo)")
            self.errorMessage = "Failed to load stunts data. Please try again. (\(fetchError.localizedDescription))"
        }
    }

    // MARK: - NSFetchedResultsControllerDelegate
    func controllerDidChangeContent(_ controller: NSFetchedResultsController<NSFetchRequestResult>) {
        if controller == stuntGroupsFRC {
            self.stuntGroups = controller.fetchedObjects as? [StuntGroup] ?? []
        } else if controller == routineSkillsFRC {
            processFetchedSkills()
        }
    }

    private func processFetchedSkills() {
        guard let allSkills = routineSkillsFRC.fetchedObjects else { return }

        // Filter for stunt or toss skills first
        let stuntAndTossSkills = allSkills.filter { skillViewModel.isStuntOrTossSkill($0) }

        // Efficiently categorize skills
        self.stuntSkills = stuntAndTossSkills.filter { !skillViewModel.isTossSkill($0.name ?? "") }
        self.tossSkills = stuntAndTossSkills.filter { skillViewModel.isTossSkill($0.name ?? "") }

        // Group skills by section name
        let sectionsDict = Dictionary(grouping: stuntAndTossSkills) { $0.sectionName ?? "Unassigned" }

        // Convert sections dict to array and sort by section order
        self.sections = sectionsDict
            .map { name, skills in
                SectionDisplayData(name: name, skills: skills)
            }
            .sorted { $0.order < $1.order }
    }

    func isGroup(_ group: StuntGroup, assignedTo skill: Skill) -> Bool {
        guard let stuntGroups = skill.stuntGroups as? Set<StuntGroup> else { return false }
        return stuntGroups.contains { $0.objectID == group.objectID }
    }
    
    func toggleGroupAssignment(for group: StuntGroup, skill: Skill) {
        if isGroup(group, assignedTo: skill) {
            skillViewModel.unassignStuntGroup(group, from: skill, context: viewContext)
        } else {
            skillViewModel.assignStuntGroup(group, to: skill, context: viewContext)
        }
    }
}

extension StuntsTabViewModel {
    /// A data structure for displaying section information in the view.
    struct SectionDisplayData: Identifiable {
        let name: String
        let skills: [Skill]

        var id: String { name }

        /// The sort order of the section, determined by the first skill's `sectionOrder`.
        var order: Int16 {
            skills.first?.sectionOrder ?? Int16.max
        }
    }
}
