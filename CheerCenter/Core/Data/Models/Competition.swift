import CoreData
import Foundation

@objc(Competition)
public class Competition: NSManagedObject {
    @nonobjc public class func fetchRequest() -> NSFetchRequest<Competition> {
        return NSFetchRequest<Competition>(entityName: "Competition")
    }

    @NSManaged public var id: UUID?
    @NSManaged public var name: String?
    @NSManaged public var date: Date?
    @NSManaged public var location: String?
    @NSManaged public var eventType: String?
    @NSManaged public var placement: Int16
    @NSManaged public var notes: String?
    @NSManaged public var scoreSheets: NSSet?
    @NSManaged public var team: Team?
}

// MARK: Generated accessors for scoreSheets
extension Competition {
    @objc(addScoreSheetsObject:)
    @NSManaged public func addToScoreSheets(_ value: ScoreSheet)

    @objc(removeScoreSheetsObject:)
    @NSManaged public func removeFromScoreSheets(_ value: ScoreSheet)

    @objc(addScoreSheets:)
    @NSManaged public func addToScoreSheets(_ values: NSSet)

    @objc(removeScoreSheets:)
    @NSManaged public func removeFromScoreSheets(_ values: NSSet)
}

extension Competition: Identifiable {}

// MARK: - Computed Properties
extension Competition {
    var scoreSheetsArray: [ScoreSheet] {
        let set = scoreSheets as? Set<ScoreSheet> ?? []
        return set.sorted { ($0.categoryName ?? "") < ($1.categoryName ?? "") }
    }

    var totalScore: Double {
        scoreSheetsArray.reduce(0) { $0 + $1.finalScore }
    }

    var formattedDate: String {
        guard let date = date else { return "No Date" }
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        return formatter.string(from: date)
    }

    var eventTypeEnum: EventType {
        get { EventType(rawValue: eventType ?? "Competition") ?? .competition }
        set { eventType = newValue.rawValue }
    }
}

// MARK: - Event Type Enum
enum EventType: String, CaseIterable, Identifiable {
    case competition = "Competition"
    case performance = "Performance"
    case showcase = "Showcase"
    case scrimmage = "Scrimmage"
    case other = "Other"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .competition: return "trophy.fill"
        case .performance: return "star.fill"
        case .showcase: return "theatermasks.fill"
        case .scrimmage: return "figure.cheerleading"
        case .other: return "calendar"
        }
    }
}
