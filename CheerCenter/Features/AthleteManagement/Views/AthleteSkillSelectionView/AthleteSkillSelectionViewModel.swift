//
//  AthleteSkillSelectionViewModel.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import CoreData
import Foundation
import SwiftUI

@MainActor
class AthleteSkillSelectionViewModel: ObservableObject {
    @Published var allSkills: [OfficialSkill] = []
    @Published var routineSkills: [OfficialSkill] = []
    @Published var isLoadingSkills = true
    @Published var availableSections: [String] = []

    // MARK: - Assignment State

    struct SkillAssignmentState {
        var selectedSkill: OfficialSkill?
        var selectedSection: String = ""
        var createdSkillID: NSManagedObjectID?
        var initialStuntGroupAssignment: StuntGroupAssignment?
        var isAssigning: Bool = false
        var errorMessage: String?
        var showingStuntGroupAssignment: Bool = false
        var showingSaveConfirmation: Bool = false
    }

    @Published var assignmentState = SkillAssignmentState()

    let athlete: Athlete
    private let viewContext: NSManagedObjectContext
    private let appState: AppStateManager

    init(athlete: Athlete, viewContext: NSManagedObjectContext, appState: AppStateManager) {
        self.athlete = athlete
        self.viewContext = viewContext
        self.appState = appState
    }

    var teamLevel: Int {
        Int(athlete.team?.level ?? 1)
    }

    func loadData() {
        loadSkills()
        loadSections()
    }

    private func loadSkills() {
        Task {
            let skills = await OfficialSkillsData.shared.getSkillsForLevel(teamLevel)
            await MainActor.run {
                self.allSkills = skills
                self.loadRoutineSkills(from: skills)
                self.isLoadingSkills = false
            }
        }
    }

    private func loadRoutineSkills(from allSkills: [OfficialSkill]) {
        guard let team = athlete.team,
            let routine = team.routine
        else {
            routineSkills = []
            return
        }

        let request: NSFetchRequest<Skill> = NSFetchRequest(entityName: "Skill")
        request.predicate = NSPredicate(format: "routine == %@", routine)

        do {
            let skills = try viewContext.fetch(request)
            let routineSkillNames = Set(skills.compactMap { $0.name })
            routineSkills = allSkills.filter { routineSkillNames.contains($0.name) }
        } catch {
            AppLogger.error(
                "AthleteSkillSelectionViewModel: Error loading routine skills: \(error.localizedDescription)",
                category: .coreData)
            routineSkills = []
        }
    }

    private func loadSections() {
        // Default sections to use if no routine or custom sections exist
        let defaultSections = ["Opening", "Stunts", "Tumbling", "Pyramid", "Closing"]

        guard let team = athlete.team, CoreDataSafetyUtils.isValidObject(team),
            let routine = team.routine, CoreDataSafetyUtils.isValidObject(routine)
        else {
            // If no valid team or routine, use defaults
            availableSections = defaultSections
            return
        }

        let skillService = SkillManagementService(context: viewContext)
        let sections = skillService.getSectionNames(for: routine)

        if sections.isEmpty {
            availableSections = defaultSections
        } else {
            availableSections = sections
        }
    }

    func createSkill() -> Skill? {
        guard let selectedSkill = assignmentState.selectedSkill,
            !assignmentState.selectedSection.isEmpty,
            let team = athlete.team,
            let routine = team.routine
        else { return nil }

        let skillService = SkillManagementService(context: viewContext)
        let sectionOrder = skillService.getNextSectionOrder(for: routine)

        if selectedSkill.isSequence, let sequenceSkills = selectedSkill.sequenceSkills {
            return skillService.addSkill(
                to: routine,
                name: selectedSkill.name,
                difficulty: selectedSkill.difficulty,
                sectionName: assignmentState.selectedSection,
                sectionNumber: sectionOrder,
                isSequence: true,
                sequenceSkills: sequenceSkills,
                categoryName: selectedSkill.category
            )
        } else {
            return skillService.addSkill(
                to: routine,
                name: selectedSkill.name,
                difficulty: selectedSkill.difficulty,
                sectionName: assignmentState.selectedSection,
                sectionNumber: sectionOrder,
                categoryName: selectedSkill.category
            )
        }
    }

    func assignAthleteToSkill(skillName: String, sectionName: String) async {
        let request: NSFetchRequest<Skill> = NSFetchRequest(entityName: "Skill")
        request.predicate = NSPredicate(
            format: "name == %@ AND sectionName == %@", skillName, sectionName)

        do {
            let skills = try viewContext.fetch(request)
            if let skill = skills.first {
                // Ensure skillViewModel is available
                guard let skillVM = appState.skillViewModel else {
                    AppLogger.error(
                        "AthleteSkillSelectionViewModel: SkillViewModel not available",
                        category: .business)
                    return
                }

                // Validate that this is not a stunt/toss skill before allowing individual athlete assignment
                if skillVM.isStuntOrTossSkill(skill) {
                    AppLogger.error(
                        "Cannot assign individual athlete to stunt/toss skill: \(skillName)",
                        category: .business)
                    return
                }

                skillVM.assignAthlete(athlete, to: skill, context: viewContext)
                // Note: Notification will be posted by the parent ViewModel after successful assignment
            }
        } catch {
            AppLogger.error(
                "AthleteSkillSelectionViewModel: Failed to toggle skill - \(error.localizedDescription)",
                category: .coreData)
        }
    }
}
