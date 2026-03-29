import CheerRulesKit
import Combine
import Foundation

@MainActor
class RoutineScorecardViewModel: ObservableObject {
    @Published var routineScore: RoutineScore?
    @Published var isLoading = false
    @Published var catalogSkills: [OfficialSkill] = []
    @Published var isLoadingCatalog = false

    let team: Team
    private let scoringEngine: RoutineScoringEngine
    private var cancellables = Set<AnyCancellable>()

    init(team: Team, scoringEngine: RoutineScoringEngine) {
        self.team = team
        self.scoringEngine = scoringEngine

        // Mirror the engine's published score
        scoringEngine.$currentScore
            .receive(on: RunLoop.main)
            .assign(to: &$routineScore)

        refresh()
    }

    func refresh() {
        scoringEngine.scoreRoutine(for: team)
        routineScore = scoringEngine.currentScore
    }

    func loadCatalog() async {
        isLoadingCatalog = true
        let level = Int(team.level)
        catalogSkills = await OfficialSkillsData.shared.getSkillsForLevel(level)
        isLoadingCatalog = false
    }

    func addSkillToRoutine(_ officialSkill: OfficialSkill) {
        guard let routine = team.routine else { return }
        let skillService = DependencyContainer.shared.skillManagementService

        let sectionName = sectionNameFromCategory(officialSkill.category)
        let sectionNumber = skillService.getNextSectionOrder(for: routine)

        _ = skillService.addSkill(
            to: routine,
            name: officialSkill.name,
            difficulty: officialSkill.difficulty,
            sectionName: sectionName,
            sectionNumber: sectionNumber,
            isSequence: officialSkill.isSequence,
            sequenceSkills: officialSkill.sequenceSkills,
            categoryName: officialSkill.category
        )

        refresh()
    }

    var totalScore: Double { routineScore?.totalScore ?? 0 }
    var maxScore: Double { routineScore?.maxPossibleScore ?? 0 }

    /// Returns (category, score) pairs for all difficulty categories.
    var categoryScores: [(category: RoutineDifficultyCategoryType, score: CategoryScore?)] {
        RoutineDifficultyCategoryType.allCases.map { category in
            (category, scoreForCategory(category))
        }
    }

    // MARK: - Private

    private func sectionNameFromCategory(_ category: String) -> String {
        let upper = category.uppercased()
        if upper.contains("STUNT") { return "Stunts" }
        if upper.contains("STANDING") { return "Standing Tumbling" }
        if upper.contains("RUNNING") { return "Running Tumbling" }
        if upper.contains("TOSS") { return "Tosses" }
        if upper.contains("PYRAMID") { return "Pyramid" }
        if upper.contains("JUMP") { return "Jumps" }
        return category
    }

    private func scoreForCategory(_ category: RoutineDifficultyCategoryType) -> CategoryScore? {
        guard let score = routineScore else { return nil }
        switch category {
        case .stunts:           return score.stunts
        case .pyramid:          return score.pyramid
        case .tosses:           return score.tosses
        case .standingTumbling: return score.standingTumbling
        case .runningTumbling:  return score.runningTumbling
        case .jumps:            return score.jumps
        }
    }
}
