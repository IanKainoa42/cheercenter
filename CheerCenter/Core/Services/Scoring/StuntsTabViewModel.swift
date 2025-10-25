import CoreData
import Combine
import SwiftUI

@MainActor
class StuntsTabViewModel: NSObject, ObservableObject, @preconcurrency NSFetchedResultsControllerDelegate {
    // MARK: - Published Properties for View
    @Published var stuntGroups: [StuntGroup] = []
    @Published var stuntSkills: [Skill] = []
    @Published var tossSkills: [Skill] = []
    
    @Published var selectedView: StuntViewMode = .groups
    @Published var showingAddStuntGroup = false
    @Published var showingAddStuntSkill = false

    // MARK: - Dependencies
    private let team: Team
    private let routine: Routine?
    private let viewContext: NSManagedObjectContext
    private let skillViewModel: SkillViewModel

    // MARK: - NSFetchedResultsControllers
    private var stuntGroupsFRC: NSFetchedResultsController<StuntGroup>
    private var routineSkillsFRC: NSFetchedResultsController<Skill>

    init(
        team: Team,
        routine: Routine?,
        viewContext: NSManagedObjectContext,
        skillViewModel: SkillViewModel
    ) {
        self.team = team
        self.routine = routine
        self.viewContext = viewContext
        self.skillViewModel = skillViewModel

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
        if let routine = routine {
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
        } catch {
            print("⚠️ Failed to fetch data for StuntsTabViewModel: \(error)")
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
        
        var newStuntSkills: [Skill] = []
        var newTossSkills: [Skill] = []
        
        // Iterate once instead of twice for better performance.
        for skill in allSkills {
            if skillViewModel.isTossSkill(skill.name ?? "") {
                newTossSkills.append(skill)
            } else if skillViewModel.isStuntSkill(skill.name ?? "") {
                newStuntSkills.append(skill)
            }
        }
        self.stuntSkills = newStuntSkills
        self.tossSkills = newTossSkills
    }
}