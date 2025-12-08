import CoreData
import Foundation

@objc(ScoreSheet)
public class ScoreSheet: NSManagedObject {
    @nonobjc public class func fetchRequest() -> NSFetchRequest<ScoreSheet> {
        return NSFetchRequest<ScoreSheet>(entityName: "ScoreSheet")
    }

    @NSManaged public var id: UUID?
    @NSManaged public var categoryName: String?
    @NSManaged public var rawScore: Double
    @NSManaged public var deductions: Double
    @NSManaged public var finalScore: Double
    @NSManaged public var maxScore: Double
    @NSManaged public var judgeNotes: String?
    @NSManaged public var competition: Competition?
}

extension ScoreSheet: Identifiable {}

// MARK: - Computed Properties
extension ScoreSheet {
    var scorePercentage: Double {
        guard maxScore > 0 else { return 0 }
        return (finalScore / maxScore) * 100
    }

    var categoryEnum: ScoreCategory {
        get { ScoreCategory(rawValue: categoryName ?? "Other") ?? .other }
        set { categoryName = newValue.rawValue }
    }
}

// MARK: - Score Category Enum
enum ScoreCategory: String, CaseIterable, Identifiable {
    case stuntDifficulty = "Stunt Difficulty"
    case stuntExecution = "Stunt Execution"
    case stuntDrivers = "Stunt Drivers"
    case pyramidDifficulty = "Pyramid Difficulty"
    case pyramidExecution = "Pyramid Execution"
    case tossesDifficulty = "Tosses Difficulty"
    case tossesExecution = "Tosses Execution"
    case standingTumblingDifficulty = "Standing Tumbling Difficulty"
    case standingTumblingExecution = "Standing Tumbling Execution"
    case runningTumblingDifficulty = "Running Tumbling Difficulty"
    case runningTumblingExecution = "Running Tumbling Execution"
    case jumpsDifficulty = "Jumps Difficulty"
    case jumpsExecution = "Jumps Execution"

    // motionDance removed (Legacy)
    case danceDifficulty = "Dance Difficulty"
    case danceExecution = "Dance Execution"
    case routineComposition = "Routine Composition"
    case routineCreativity = "Routine Creativity"
    case formationsTransitions = "Formations & Transitions"
    case showmanship = "Showmanship"
    case overall = "Overall"
    case other = "Other"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .stuntDifficulty, .stuntExecution, .stuntDrivers: return "person.3.fill"
        case .pyramidDifficulty, .pyramidExecution: return "triangle.fill"
        case .tossesDifficulty, .tossesExecution: return "arrow.up.circle.fill"
        case .standingTumblingDifficulty, .standingTumblingExecution: return "figure.gymnastics"
        case .runningTumblingDifficulty, .runningTumblingExecution: return "figure.run"
        case .jumpsDifficulty, .jumpsExecution: return "arrow.up.forward"

        case .danceDifficulty, .danceExecution: return "music.note"
        case .routineComposition, .routineCreativity: return "doc.text.fill"
        case .formationsTransitions: return "arrow.left.and.right.circle.fill"
        case .showmanship: return "sparkles"
        case .overall: return "star.fill"
        case .other: return "square.grid.2x2"
        }
    }

    var displayOrder: Int {
        switch self {
        case .stuntDifficulty: return 0
        case .stuntExecution: return 1
        case .stuntDrivers: return 2
        case .pyramidDifficulty: return 3
        case .pyramidExecution: return 4
        case .tossesDifficulty: return 5
        case .tossesExecution: return 6
        case .standingTumblingDifficulty: return 7
        case .standingTumblingExecution: return 8
        case .runningTumblingDifficulty: return 9
        case .runningTumblingExecution: return 10
        case .jumpsDifficulty: return 11
        case .jumpsExecution: return 12

        // motionDance (13) removed
        case .danceDifficulty: return 14
        case .danceExecution: return 15
        case .routineComposition: return 16
        case .routineCreativity: return 17
        case .formationsTransitions: return 18
        case .showmanship: return 19
        case .overall: return 20
        case .other: return 21
        }
    }
}
