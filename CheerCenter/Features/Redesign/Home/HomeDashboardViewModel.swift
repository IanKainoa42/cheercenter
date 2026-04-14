import CheerRulesKit
import Combine
import Foundation

@MainActor
class HomeDashboardViewModel: ObservableObject {
    @Published var overallHitRate: Double = 0
    @Published var lastPracticeDate: Date?
    @Published var lastPracticeMistakeCount: Int = 0
    @Published var showPracticeOverlay = false
    @Published var routineScore: RoutineScore?

    let team: Team
    let runThruService: RunThruService
    let scoringEngine: RoutineScoringEngine

    private var cancellables = Set<AnyCancellable>()

    init(team: Team, runThruService: RunThruService, scoringEngine: RoutineScoringEngine) {
        self.team = team
        self.runThruService = runThruService
        self.scoringEngine = scoringEngine

        // Mirror the engine's published score
        scoringEngine.$currentScore
            .receive(on: RunLoop.main)
            .assign(to: &$routineScore)
    }

    func loadData() async {
        // Score the routine
        scoringEngine.scoreRoutine(for: team)
        routineScore = scoringEngine.currentScore

        // Load recent run-thrus for hit rates
        do {
            let recentRunThrus = try await runThruService.fetchRunThrus(for: team, limit: 10)

            if let latest = recentRunThrus.first {
                lastPracticeDate = latest.date
                lastPracticeMistakeCount = latest.mistakeCount
            }

            guard !recentRunThrus.isEmpty else {
                overallHitRate = 0
                return
            }

            let totalSlots = countRoutineSkillSlots()
            guard totalSlots > 0 else { return }

            var rates: [Double] = []
            for runThru in recentRunThrus {
                let mistakes = runThru.mistakesArray.map { mistake -> HitRateCalculator.MistakeEntry in
                    // Manual mapping for legacy records to preserve granularity
                    let mappedType: PerformanceStatus
                    switch mistake.mistakeType {
                    case "bobble": mappedType = .buildingBobble
                    case "fall": mappedType = .buildingFall
                    case "majorFall": mappedType = .majorBuildingFall
                    default: mappedType = PerformanceStatus(rawValue: mistake.mistakeType) ?? .multipleIssues
                    }

                    return HitRateCalculator.MistakeEntry(
                        sectionName: mistake.sectionName,
                        skillName: mistake.skillName,
                        mistakeType: mappedType
                    )
                }
                rates.append(HitRateCalculator.hitRate(totalSkillSlots: totalSlots, mistakes: mistakes))
            }
            overallHitRate = rates.reduce(0, +) / Double(rates.count)
        } catch {
            AppLogger.error("Failed to load dashboard data: \(error)", category: .business)
        }
    }

    // MARK: - Computed

    var teamName: String { team.name ?? "My Team" }

    // MARK: - Private

    private func countRoutineSkillSlots() -> Int {
        guard let skills = team.routine?.skills as? Set<Skill> else { return 0 }
        return skills.count
    }
}
