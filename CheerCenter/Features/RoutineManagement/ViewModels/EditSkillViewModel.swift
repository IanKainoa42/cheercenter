import Foundation
import Combine
import CoreData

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
        let newAthletes = (skill.athletes?.allObjects as? [Athlete])?
            .sorted(by: { ($0.name ?? "") < ($1.name ?? "") }) ?? []

        let newStuntGroups = (skill.stuntGroups?.allObjects as? [StuntGroup])?
            .sorted(by: { ($0.name ?? "") < ($1.name ?? "") }) ?? []

        if newAthletes != sortedAthletes {
            sortedAthletes = newAthletes
        }

        if newStuntGroups != sortedStuntGroups {
            sortedStuntGroups = newStuntGroups
        }
    }
}
