import CoreData
import Foundation
import SwiftUI
import Combine

@MainActor
final class StuntsTabViewModel: NSObject, ObservableObject, NSFetchedResultsControllerDelegate {
    
    // MARK: - Published Properties    
    @Published var selectedView: StuntViewMode = .sequences
    @Published var activeSheet: StuntsTabSheet?
    @Published var errorMessage: String?
    
    // Data properties
    @Published var stuntSkills: [Skill] = []
    @Published var tossSkills: [Skill] = []
    @Published var sections: [(name: String, skills: [Skill])] = []
    @Published var stuntGroups: [StuntGroup] = []    
    @Published var sequences: [StuntSequence] = []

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
    private var stuntSequencesFRC: NSFetchedResultsController<StuntSequence>! // New FRC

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
        
        // Stunt Sequences FRC (New)
        let sequencesRequest: NSFetchRequest<StuntSequence> = StuntSequence.fetchRequest()
        sequencesRequest.predicate = NSPredicate(format: "routine == %@", routine)
        sequencesRequest.sortDescriptors = [NSSortDescriptor(keyPath: \StuntSequence.name, ascending: true)]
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
            processFetchedStuntSequences(stuntSequencesFRC.fetchedObjects ?? []) // Process new entities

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
    
    private func processFetchedStuntSequences(_ sequences: [StuntSequence]) {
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
        
        if let sequences = controller.fetchedObjects as? [StuntSequence] {
            processFetchedStuntSequences(sequences) // Corrected method name
        }
    }
    
    // MARK: - Stunt Group Assignment Logic
    
}

// MARK: - Data Mutation
extension StuntsTabViewModel {
    
    func moveSkill(from source: IndexSet, to destination: Int, in sequence: StuntSequence) async {
        await performBackgroundTask { [weak self] context in
            guard let self else { return }
            let sequenceInContext = try context.existingObject(with: sequence.objectID) as! StuntSequence
            
            var skills = (sequenceInContext.skills as? Set<Skill> ?? []).sorted { $0.sectionOrder < $1.sectionOrder }
            skills.move(fromOffsets: source, toOffset: destination)
            
            for (index, skill) in skills.enumerated() {
                skill.sectionOrder = Int16(index)
            }
        }
    }
    
    func deleteSkill(at offsets: IndexSet, from sequence: StuntSequence) async {
        await performBackgroundTask { [weak self] context in
            guard let self else { return }
            let sequenceInContext = try context.existingObject(with: sequence.objectID) as! StuntSequence
            let allSkills = (sequenceInContext.skills as? Set<Skill> ?? []).sorted { $0.sectionOrder < $1.sectionOrder }
            
            var remainingSkills = allSkills
            remainingSkills.remove(atOffsets: offsets)
            
            for index in offsets {
                let skillToDelete = allSkills[index]
                context.delete(skillToDelete)
            }
            
            for (index, skill) in remainingSkills.enumerated() {
                skill.sectionOrder = Int16(index)
            }
        }
    }
    
    func deleteSequence(_ sequence: StuntSequence) async {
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
        let backgroundContext = viewContext.newBackgroundContext()
        
        await backgroundContext.perform {
            do {
                try operation(backgroundContext)
                if backgroundContext.hasChanges {
                    try backgroundContext.save()
                }
            } catch {
                DispatchQueue.main.async {
                    self.errorMessage = "Failed to save changes: \(error.localizedDescription)"
                }
            }
        }
    }
}

// MARK: - Protocol for Mocking

protocol SkillViewModelProtocol {
    func isStuntOrTossSkill(_ skill: Skill) -> Bool
    func isTossSkill(_ skillName: String) -> Bool
    func assignStuntGroup(_ group: StuntGroup, to skill: Skill, context: NSManagedObjectContext)
    func unassignStuntGroup(_ group: StuntGroup, from skill: Skill, context: NSManagedObjectContext)
}

// Make the real SkillViewModel conform to the protocol
extension SkillViewModel: SkillViewModelProtocol {}