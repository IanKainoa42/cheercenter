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
    case stuntDOD = "Stunt DOD"
    case stuntMPD = "Stunt MPD"
    case stuntExecution = "Stunt Execution"
    case stuntDrivers = "Stunt Drivers"
    case pyramidDifficulty = "Pyramid Difficulty"
    case pyramidExecution = "Pyramid Execution"
    case tossesDifficulty = "Tosses Difficulty"
    case tossesExecution = "Tosses Execution"
    case standingTumblingDifficulty = "Standing Tumbling Difficulty"
    case standingTumblingDOD = "Standing Tumbling DOD"
    case standingTumblingExecution = "Standing Tumbling Execution"
    case runningTumblingDifficulty = "Running Tumbling Difficulty"
    case runningTumblingDOD = "Running Tumbling DOD"
    case runningTumblingMPD = "Running Tumbling MPD"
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
        case .stuntDifficulty, .stuntDOD, .stuntMPD, .stuntExecution, .stuntDrivers:
            return "person.3.fill"
        case .pyramidDifficulty, .pyramidExecution: return "triangle.fill"
        case .tossesDifficulty, .tossesExecution: return "arrow.up.circle.fill"
        case .standingTumblingDifficulty, .standingTumblingDOD, .standingTumblingExecution:
            return "figure.gymnastics"
        case .runningTumblingDifficulty, .runningTumblingDOD, .runningTumblingMPD,
            .runningTumblingExecution:
            return "figure.run"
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
        case .stuntDOD: return 1
        case .stuntMPD: return 2
        case .stuntExecution: return 3
        case .stuntDrivers: return 4
        case .pyramidDifficulty: return 5
        case .pyramidExecution: return 6
        case .tossesDifficulty: return 7
        case .tossesExecution: return 8
        case .standingTumblingDifficulty: return 9
        case .standingTumblingDOD: return 10
        case .standingTumblingExecution: return 11
        case .runningTumblingDifficulty: return 12
        case .runningTumblingDOD: return 13
        case .runningTumblingMPD: return 14
        case .runningTumblingExecution: return 15
        case .jumpsDifficulty: return 16
        case .jumpsExecution: return 17
        case .danceDifficulty: return 18
        case .danceExecution: return 19
        case .routineComposition: return 20
        case .routineCreativity: return 21
        case .formationsTransitions: return 22
        case .showmanship: return 23
        case .overall: return 24
        case .other: return 25
        }
    }
}
