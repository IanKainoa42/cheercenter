import Combine
import CoreData
import Foundation

@MainActor
class EditSkillViewModel: ObservableObject {
    private let skill: Skill

    @Published var sortedAthletes: [Athlete] = []
    @Published var sortedStuntGroups: [StuntGroup] = []

    private var cancellables = Set<AnyCancellable>()

    init(skill: Skill) {
        self.skill = skill
        updateSortedLists()
    }

    func refresh() {
        updateSortedLists()
    }

    private func updateSortedLists() {
        let athletesList = skill.athletes?.allObjects as? [Athlete] ?? []
        let newAthletes = athletesList.sorted { ($0.name ?? "") < ($1.name ?? "") }

        let stuntGroupsList = skill.stuntGroups?.allObjects as? [StuntGroup] ?? []
        let newStuntGroups = stuntGroupsList.sorted { ($0.name ?? "") < ($1.name ?? "") }

        if newAthletes != sortedAthletes {
            sortedAthletes = newAthletes
        }

        if newStuntGroups != sortedStuntGroups {
            sortedStuntGroups = newStuntGroups
        }
    }
}
