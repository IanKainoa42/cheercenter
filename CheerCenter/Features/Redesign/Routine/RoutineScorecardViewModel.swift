import CheerRulesKit
import Combine
import Foundation

@MainActor
class RoutineScorecardViewModel: ObservableObject {
    @Published var routineScore: RoutineScore?
    @Published var isLoading = false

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

    var totalScore: Double { routineScore?.totalScore ?? 0 }
    var maxScore: Double { routineScore?.maxPossibleScore ?? 0 }

    /// Returns (category, score) pairs for all difficulty categories.
    var categoryScores: [(category: RoutineDifficultyCategoryType, score: CategoryScore?)] {
        RoutineDifficultyCategoryType.allCases.map { category in
            (category, scoreForCategory(category))
        }
    }

    // MARK: - Private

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
