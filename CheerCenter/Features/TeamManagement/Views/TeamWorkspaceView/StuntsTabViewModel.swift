import CoreData
import Foundation
import SwiftUI
import Combine

// Provide sheet options formerly defined elsewhere
enum StuntsTabSheet: Identifiable {
    case addStuntGroup
    case addStuntSkill
    case addSection
    case addSequence
    case addSkillForSection(String)

    var id: String {
        switch self {
        case .addStuntGroup: return "addStuntGroup"
        case .addStuntSkill: return "addStuntSkill"
        case .addSection: return "addSection"
        case .addSequence: return "addSequence"
        case .addSkillForSection(let name): return "addSkillForSection-\(name)"
        }
    }
}

@MainActor
final class StuntsTabViewModel: NSObject, ObservableObject, @preconcurrency NSFetchedResultsControllerDelegate {
    
    // MARK: - Published Properties    
    @Published var selectedView: StuntViewMode = .sequences
    @Published var activeSheet: StuntsTabSheet?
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

    // MARK: - FRCs
    private var skillsFRC: NSFetchedResultsController<Skill>!
    var stuntGroupsFRC: NSFetchedResultsController<StuntGroup>! // Made internal for testability
    private var stuntSequencesFRC: NSFetchedResultsController<Skill>!

    // MARK: - Initialization
    init(
        team: Team,
        routine: Routine?,
        viewContext: NSManagedObjectContext,
        skillViewModel: SkillViewModelProtocol,
        stuntGroupViewModel: StuntGroupViewModel
    ) {
        self.team = team
        self.routine = routine
        self.viewContext = viewContext
        self.skillViewModel = skillViewModel
        self.stuntGroupViewModel = stuntGroupViewModel
        self.skillStuntAssignmentService = SkillStuntAssignmentService(context: viewContext)
        super.init()
        
        if routine != nil {
            initializeFRCs()
        }
    }

    private func initializeFRCs() {
        guard let routine = routine else { return }

        // Skills FRC
        let skillsRequest: NSFetchRequest<Skill> = Skill.fetchRequest()        
        skillsRequest.predicate = NSPredicate(format: "routine == %@", routine)
        skillsRequest.sortDescriptors = [NSSortDescriptor(keyPath: \Skill.sectionOrder, ascending: true), NSSortDescriptor(keyPath: \Skill.name, ascending: true)]
        skillsFRC = NSFetchedResultsController(fetchRequest: skillsRequest, managedObjectContext: viewContext, sectionNameKeyPath: nil, cacheName: nil)
        skillsFRC.delegate = self

        // Stunt Groups FRC
        let groupsRequest: NSFetchRequest<StuntGroup> = StuntGroup.fetchRequest()
        groupsRequest.predicate = NSPredicate(format: "team == %@", team)        
        groupsRequest.propertiesToFetch = ["name", "id"] // Fetch only what's needed
        groupsRequest.fetchBatchSize = 20 // Enable batch fetching
        groupsRequest.sortDescriptors = [NSSortDescriptor(keyPath: \StuntGroup.name, ascending: true)]
        stuntGroupsFRC = NSFetchedResultsController(fetchRequest: groupsRequest, managedObjectContext: viewContext, sectionNameKeyPath: nil, cacheName: nil)
        stuntGroupsFRC.delegate = self
        
        // Sequence skills FRC (skills flagged as sequences)
        let sequencesRequest: NSFetchRequest<Skill> = Skill.fetchRequest()
        sequencesRequest.predicate = NSPredicate(format: "routine == %@ AND isSequence == YES", routine)
        sequencesRequest.sortDescriptors = [NSSortDescriptor(key: "name", ascending: true)]
        stuntSequencesFRC = NSFetchedResultsController(fetchRequest: sequencesRequest, managedObjectContext: viewContext, sectionNameKeyPath: nil, cacheName: nil)
        stuntSequencesFRC.delegate = self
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
            try stuntSequencesFRC.performFetch() // Fetch new entities
            
            processFetchedSkills(skillsFRC.fetchedObjects ?? [])
            processFetchedStuntGroups(stuntGroupsFRC.fetchedObjects ?? [])
            processFetchedStuntSequences(stuntSequencesFRC.fetchedObjects ?? [])

        } catch {
            self.errorMessage = "Failed to load stunts data: \(error.localizedDescription)"
        }
    }

    // MARK: - Data Processing

    private func processFetchedSkills(_ skills: [Skill]) {
        // Categorize skills into stunts and tosses
        stuntSkills = skills.filter { skillViewModel.isStuntOrTossSkill($0) && !skillViewModel.isTossSkill($0.name ?? "") }
        tossSkills = skills.filter { skillViewModel.isTossSkill($0.name ?? "") }

        // Group all skills by section for the "Routine Sections" view
        let allSkills = stuntSkills + tossSkills
        let groupedBySection = Dictionary(grouping: allSkills, by: { $0.sectionName ?? "Unassigned" })
        
        self.sections = groupedBySection.map { (name, skills) in
            (name: name, skills: skills.sorted(by: { $0.sectionOrder < $1.sectionOrder }))
        }.sorted(by: { $0.skills.first?.sectionOrder ?? 0 < $1.skills.first?.sectionOrder ?? 0 })
    }

    private func processFetchedStuntGroups(_ groups: [StuntGroup]) {
        self.stuntGroups = groups
    }
    
    private func processFetchedStuntSequences(_ sequences: [Skill]) {
        self.sequences = sequences
    }

    // MARK: - NSFetchedResultsControllerDelegate

    func controllerDidChangeContent(_ controller: NSFetchedResultsController<NSFetchRequestResult>) {
        // When data changes, re-fetch and re-process everything to ensure UI consistency.
        // This is a simple and robust way to handle updates.
        if let skills = controller.fetchedObjects as? [Skill] {
            processFetchedSkills(skills)
        }
        
        if let groups = controller.fetchedObjects as? [StuntGroup] {
            processFetchedStuntGroups(groups)
        }
        
        if let sequences = controller.fetchedObjects as? [Skill] {
            processFetchedStuntSequences(sequences) // Corrected method name
        }
    }
    
    // MARK: - Stunt Group Assignment Logic
    
}

// MARK: - Data Mutation
extension StuntsTabViewModel {
    
    func moveSkill(from source: IndexSet, to destination: Int, in sequence: Skill) async {
        // No-op placeholder: sequence children are not modeled separately in Core Data.
        // You may parse and persist `sequence.sequenceSkills` ordering here if needed.
    }
    
    func deleteSkill(at offsets: IndexSet, from sequence: Skill) async {
        // No-op placeholder for sequence child deletion.
    }
    
    func deleteSequence(_ sequence: Skill) async {
        await performBackgroundTask { context in
            let sequenceInContext = try context.existingObject(with: sequence.objectID)
            context.delete(sequenceInContext)
        }
    }
    
    func toggleGroupAssignment(for group: StuntGroup, skill: Skill) async {
        await performBackgroundTask { [weak self] context in
            guard self != nil else { return }
            
            let skillInContext = try context.existingObject(with: skill.objectID) as! Skill
            let groupInContext = try context.existingObject(with: group.objectID) as! StuntGroup
            
            let skillGroups = skillInContext.mutableSetValue(forKey: "stuntGroups")
            if skillGroups.contains(groupInContext) {
                skillGroups.remove(groupInContext)
            } else {
                skillGroups.add(groupInContext)
            }
        }
    }
    
    private func performBackgroundTask(_ operation: @escaping (NSManagedObjectContext) throws -> Void) async {
        let backgroundContext = NSManagedObjectContext(concurrencyType: .privateQueueConcurrencyType)
        backgroundContext.parent = viewContext

        await backgroundContext.perform {
            do {
                try operation(backgroundContext)
                if backgroundContext.hasChanges {
                    try backgroundContext.save()
                    // Propagate to parent (main) context
                    Task { @MainActor in
                        try? self.viewContext.save()
                    }
                }
            } catch {
                DispatchQueue.main.async {
                    self.errorMessage = "Failed to save changes: \(error.localizedDescription)"
                }
            }
        }
    }
}
