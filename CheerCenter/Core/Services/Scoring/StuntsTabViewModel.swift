import CoreData
import Combine
import SwiftUI

@MainActor
class StuntsTabViewModel: NSObject, ObservableObject, @preconcurrency NSFetchedResultsControllerDelegate {
    private enum SectionSkillType {
        case stunt
        case toss
        case other
    }

    // MARK: - Published Properties for View
    @Published var stuntGroups: [StuntGroup] = []
    @Published var stuntSkills: [Skill] = []
    @Published var tossSkills: [Skill] = []
    @Published var sections: [(name: String, skills: [Skill])] = []
    
    @Published var selectedView: StuntViewMode = .groups
    @Published var showingAddStuntGroup = false
    @Published var showingAddStuntSkill = false
    @Published var showingAddSection = false
    @Published var showingAddSkillForSection: String? = nil

    // MARK: - Dependencies
    let team: Team
    let routine: Routine?
    private let viewContext: NSManagedObjectContext
    let skillViewModel: SkillViewModel
    let stuntGroupViewModel: StuntGroupViewModel

    // MARK: - NSFetchedResultsControllers
    private var stuntGroupsFRC: NSFetchedResultsController<StuntGroup>
    private var routineSkillsFRC: NSFetchedResultsController<Skill>

    init(
        team: Team,
        routine: Routine?,
        viewContext: NSManagedObjectContext,
        skillViewModel: SkillViewModel,
        stuntGroupViewModel: StuntGroupViewModel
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
            print("Failed to fetch data for StuntsTabViewModel: \(error)")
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
        var sectionsDict: [String: [Skill]] = [:]
        
        for skill in allSkills {
            let skillType = classify(skill: skill)
            switch skillType {
            case .toss:
                newTossSkills.append(skill)
                let sectionName = skill.sectionName ?? "Unassigned"
                sectionsDict[sectionName, default: []].append(skill)
            case .stunt:
                newStuntSkills.append(skill)
                let sectionName = skill.sectionName ?? "Unassigned"
                sectionsDict[sectionName, default: []].append(skill)
            case .other:
                continue
            }
        }
        
        self.stuntSkills = newStuntSkills
        self.tossSkills = newTossSkills
        
        // Convert sections dict to array and sort by section order
        // Only include sections that have at least one stunt or toss skill
        self.sections = sectionsDict.compactMap { name, skills in
            // Only include sections with stunt or toss skills
            let hasRelevantSkills = skills.contains { skill in
                let type = classify(skill: skill)
                return type == .stunt || type == .toss
            }
            return hasRelevantSkills ? (name, skills) : nil
        }
        .sorted { section1, section2 in
            let order1 = section1.skills.first?.sectionOrder ?? 0
            let order2 = section2.skills.first?.sectionOrder ?? 0
            return order1 < order2
        }
    }

    private func classify(skill: Skill) -> SectionSkillType {
        let rawName = skill.name ?? ""
        let skillName = rawName.lowercased()
        let sectionName = (skill.sectionName ?? "").lowercased()

        let isKnownToss = skillViewModel.isTossSkill(rawName) || skillViewModel.isTossSkillByCategory(skill)
        let tossHeuristics = sectionName.contains("toss")
            || skillName.contains("toss")
            || skillName.contains("basket")
            || skillName.contains("ball up")

        if isKnownToss || tossHeuristics {
            return .toss
        }

        let isKnownStunt = skillViewModel.isStuntSkill(rawName)
            || skillViewModel.isStuntSkillByCategory(skill)
            || skillViewModel.isStuntOrTossSkill(skill)
        let stuntHeuristics = sectionName.contains("stunt")
            || sectionName.contains("pyramid")
            || skillName.contains("stunt")
            || skillName.contains("pyramid")
            || skillName.contains("liberty")
            || skillName.contains("cupie")
            || skillName.contains("rewind")

        if isKnownStunt || stuntHeuristics {
            return .stunt
        }

        return .other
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
