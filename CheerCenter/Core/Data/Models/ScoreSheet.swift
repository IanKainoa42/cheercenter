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
    case stunts = "Stunts"
    case pyramids = "Pyramids"
    case tosses = "Tosses"
    case standingTumbling = "Standing Tumbling"
    case runningTumbling = "Running Tumbling"
    case jumps = "Jumps"
    case motionDance = "Motion/Dance"
    case overall = "Overall"
    case other = "Other"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .stunts: return "person.3.fill"
        case .pyramids: return "triangle.fill"
        case .tosses: return "arrow.up.circle.fill"
        case .standingTumbling: return "figure.gymnastics"
        case .runningTumbling: return "figure.run"
        case .jumps: return "arrow.up.forward"
        case .motionDance: return "music.note"
        case .overall: return "star.fill"
        case .other: return "square.grid.2x2"
        }
    }

    var displayOrder: Int {
        switch self {
        case .stunts: return 0
        case .pyramids: return 1
        case .tosses: return 2
        case .standingTumbling: return 3
        case .runningTumbling: return 4
        case .jumps: return 5
        case .motionDance: return 6
        case .overall: return 7
        case .other: return 8
        }
    }
}
