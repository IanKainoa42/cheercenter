import CheerRulesKit
import CoreData
import Foundation

@objc(PracticeSession)
public class PracticeSession: NSManagedObject {
    @nonobjc public class func fetchRequest() -> NSFetchRequest<PracticeSession> {
        NSFetchRequest<PracticeSession>(entityName: "PracticeSession")
    }

    @NSManaged public var date: Date?
    @NSManaged public var focus: String?
    @NSManaged public var id: UUID?
    @NSManaged public var notes: String?
    @NSManaged public var performances: NSSet?
    @NSManaged public var routine: Routine?
    @NSManaged public var team: Team?
    @NSManaged public var executionScore: ExecutionScoreSheet?
}

// MARK: Generated accessors for performances
extension PracticeSession {
    @objc(addPerformancesObject:)
    @NSManaged public func addToPerformances(_ value: SkillPerformance)

    @objc(removePerformancesObject:)
    @NSManaged public func removeFromPerformances(_ value: SkillPerformance)

    @objc(addPerformances:)
    @NSManaged public func addToPerformances(_ values: NSSet)

    @objc(removePerformances:)
    @NSManaged public func removeFromPerformances(_ values: NSSet)
}

extension PracticeSession: Identifiable {}

@objc(ExecutionScoreSheet)
public class ExecutionScoreSheet: NSManagedObject {
    @nonobjc public class func fetchRequest() -> NSFetchRequest<ExecutionScoreSheet> {
        NSFetchRequest<ExecutionScoreSheet>(entityName: "ExecutionScoreSheet")
    }

    @NSManaged public var id: UUID?

    // Stunt Execution (Start Value 4.0)
    // 0.3 = bases/spotters, 0.3 = top person, 0.3 transitions/dismounts, 0.3 synchronization
    @NSManaged public var stuntBasesDeduction: Double
    @NSManaged public var stuntTopDeduction: Double
    @NSManaged public var stuntTransitionsDeduction: Double
    @NSManaged public var stuntSyncDeduction: Double

    // Pyramid Execution (Start Value 4.0)
    // 0.3 for bases/spotters, 0.3 = top person, 0.3 = transitions/dismounts, 0.3 = synchronization
    @NSManaged public var pyramidBasesDeduction: Double
    @NSManaged public var pyramidTopDeduction: Double
    @NSManaged public var pyramidTransitionsDeduction: Double
    @NSManaged public var pyramidSyncDeduction: Double

    // Toss Execution (Start Value 2.0)
    // 0.3 = top person, 0.3 = bases/spotters, 0.1 = height
    @NSManaged public var tossTopDeduction: Double
    @NSManaged public var tossBasesDeduction: Double
    @NSManaged public var tossHeightDeduction: Double

    // Jump Execution (Start Value 2.0)
    // 0.3 = leg placement, 0.3 = arm placement, 0.1 = synchronization
    @NSManaged public var jumpLegsDeduction: Double
    @NSManaged public var jumpArmsDeduction: Double
    @NSManaged public var jumpSyncDeduction: Double

    // Standing Tumbling Execution (Start Value 4.0)
    // 0.3 = approach, 0.3 = body control, 0.3 = landings, 0.3 = synchronization
    @NSManaged public var standingTumbleApproachDeduction: Double
    @NSManaged public var standingTumbleBodyDeduction: Double
    @NSManaged public var standingTumbleLandingsDeduction: Double
    @NSManaged public var standingTumbleSyncDeduction: Double

    // Running Tumbling Execution (Start Value 4.0)
    // 0.3 = approach, 0.3 = body control, 0.3 = landings, 0.3 = synchronization
    @NSManaged public var runningTumbleApproachDeduction: Double
    @NSManaged public var runningTumbleBodyDeduction: Double
    @NSManaged public var runningTumbleLandingsDeduction: Double
    @NSManaged public var runningTumbleSyncDeduction: Double

    @NSManaged public var measureOf: PracticeSession?
}

extension ExecutionScoreSheet: Identifiable {}

extension ExecutionScoreSheet {
    struct ExecutionCategoryScore: Identifiable {
        let id: String
        let category: ScoreCategory
        let title: String
        let score: Double
        let maxScore: Double
    }

    var stuntScore: Double {
        let startValue = maxScore(for: .stuntExecution, fallback: 4.0)
        let deductions =
            stuntBasesDeduction + stuntTopDeduction + stuntTransitionsDeduction + stuntSyncDeduction
        return max(0, startValue - deductions)
    }

    var pyramidScore: Double {
        let startValue = maxScore(for: .pyramidExecution, fallback: 4.0)
        let deductions =
            pyramidBasesDeduction + pyramidTopDeduction + pyramidTransitionsDeduction
            + pyramidSyncDeduction
        return max(0, startValue - deductions)
    }

    var tossScore: Double {
        let startValue = maxScore(for: .tossesExecution, fallback: 2.0)
        let deductions = tossTopDeduction + tossBasesDeduction + tossHeightDeduction
        return max(0, startValue - deductions)
    }

    var jumpScore: Double {
        let startValue = maxScore(for: .jumpsExecution, fallback: 2.0)
        let deductions = jumpLegsDeduction + jumpArmsDeduction + jumpSyncDeduction
        return max(0, startValue - deductions)
    }

    var standingTumbleScore: Double {
        let startValue = maxScore(for: .standingTumblingExecution, fallback: 4.0)
        let deductions =
            standingTumbleApproachDeduction + standingTumbleBodyDeduction
            + standingTumbleLandingsDeduction + standingTumbleSyncDeduction
        return max(0, startValue - deductions)
    }

    var runningTumbleScore: Double {
        let startValue = maxScore(for: .runningTumblingExecution, fallback: 4.0)
        let deductions =
            runningTumbleApproachDeduction + runningTumbleBodyDeduction
            + runningTumbleLandingsDeduction + runningTumbleSyncDeduction
        return max(0, startValue - deductions)
    }

    var executionScores: [ExecutionCategoryScore] {
        ScoreSheetDefaults.executionOrder.compactMap { category in
            guard let maxScore = ScoreSheetDefaults.maxScore(for: category) else { return nil }
            return ExecutionCategoryScore(
                id: category.rawValue,
                category: category,
                title: ScoreSheetDefaults.executionTitle(for: category),
                score: score(for: category),
                maxScore: maxScore
            )
        }
    }

    var totalExecutionScore: Double {
        executionScores.reduce(0) { $0 + $1.score }
    }

    var maxTotalScore: Double {
        executionScores.reduce(0) { $0 + $1.maxScore }
    }

    private func maxScore(for category: ScoreCategory, fallback: Double) -> Double {
        ScoreSheetDefaults.maxScore(for: category) ?? fallback
    }

    private func score(for category: ScoreCategory) -> Double {
        switch category {
        case .stuntExecution:
            return stuntScore
        case .pyramidExecution:
            return pyramidScore
        case .tossesExecution:
            return tossScore
        case .jumpsExecution:
            return jumpScore
        case .standingTumblingExecution:
            return standingTumbleScore
        case .runningTumblingExecution:
            return runningTumbleScore
        default:
            return 0.0
        }
    }
}
