import CheerRulesKit
import CoreData
import Foundation

@objc(Competition)
public class Competition: NSManagedObject {
    @nonobjc public class func fetchRequest() -> NSFetchRequest<Competition> {
        NSFetchRequest<Competition>(entityName: "Competition")
    }

    @NSManaged public var id: UUID?
    @NSManaged public var name: String?
    @NSManaged public var date: Date?
    @NSManaged public var location: String?
    @NSManaged public var eventType: String?
    @NSManaged public var placement: Int16
    @NSManaged public var notes: String?
    @NSManaged public var scoreSheets: NSSet?
    @NSManaged public var deductions: NSSet?
    @NSManaged public var team: Team?

    @objc public var sectionIdentifier: String {
        guard let date = date else { return "Unknown" }
        return String(Calendar.current.component(.year, from: date))
    }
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

// MARK: Generated accessors for deductions
extension Competition {
    @objc(addDeductionsObject:)
    @NSManaged public func addToDeductions(_ value: CompetitionDeduction)

    @objc(removeDeductionsObject:)
    @NSManaged public func removeFromDeductions(_ value: CompetitionDeduction)

    @objc(addDeductions:)
    @NSManaged public func addToDeductions(_ values: NSSet)

    @objc(removeDeductions:)
    @NSManaged public func removeFromDeductions(_ values: NSSet)
}

extension Competition: Identifiable {}

// MARK: - Computed Properties
extension Competition {
    public var scoreSheetsArray: [ScoreSheet] {
        let set = scoreSheets as? Set<ScoreSheet> ?? []
        return set.sorted { $0.categoryEnum.displayOrder < $1.categoryEnum.displayOrder }
    }

    public var deductionsArray: [CompetitionDeduction] {
        let set = deductions as? Set<CompetitionDeduction> ?? []
        return set.sorted { ($0.amount) > ($1.amount) }  // Sort by highest deduction first
    }

    var totalScore: Double {
        let rawTotal = scoreSheetsArray.reduce(0) { $0 + $1.finalScore }
        // If we move to global deductions, we sum them up here.
        // Note: ScoreSheet.finalScore already subtracts its own deductions.
        // If we want GLOBAL deductions, we subtract them from the total of standard scores.
        let globalDeductions = deductionsArray.reduce(0) { $0 + $1.amount }
        return max(0, rawTotal - globalDeductions)
    }

    var formattedDate: String {
        date?.formatted(date: .abbreviated, time: .omitted) ?? "N/A"
    }

    var eventTypeEnum: EventType {
        get { EventType(rawValue: eventType ?? "") ?? .competition }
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

// MARK: - CompetitionDeduction
@objc(CompetitionDeduction)
public class CompetitionDeduction: NSManagedObject, Identifiable {
    @NSManaged public var id: UUID?
    @NSManaged public var amount: Double
    @NSManaged public var deductionType: String?
    @NSManaged public var notes: String?
    @NSManaged public var impact: String?
    @NSManaged public var groupName: String?
    @NSManaged public var competition: Competition?
    @NSManaged public var athlete: Athlete?
    @NSManaged public var stuntGroup: StuntGroup?
    @NSManaged public var skill: Skill?
}

extension CompetitionDeduction {
    // Deprecated: Access via performanceStatus
    enum DeductionType: String, CaseIterable, Identifiable {
        case fall = "Fall"
        case bobble = "Bobble"
        case boundary = "Boundary"
        case time = "Time Violation"
        case legality = "Legality"
        case other = "Other"

        var id: String { rawValue }

        var icon: String {
            switch self {
            case .fall: return "arrow.down.circle.fill"
            case .bobble: return "exclamationmark.triangle.fill"
            case .boundary: return "rectangle.dashed"
            case .time: return "clock.badge.exclamationmark"
            case .legality: return "hand.raised.fill"
            case .other: return "questionmark.circle"
            }
        }
    }

    var performanceStatus: PerformanceStatus {
        get {
            guard let typeStr = deductionType else { return .athleteFall }
            // Try to match PerformanceStatus raw value
            if let status = PerformanceStatus(rawValue: typeStr) {
                return status
            }
            // Fallback for legacy data (convert old string enums if necessary or default)
            return .athleteFall
        }
        set {
            deductionType = newValue.rawValue
        }
    }

    // Legacy support
    var type: DeductionType {
        get {
            guard let typeStr = deductionType else { return .other }
            return DeductionType(rawValue: typeStr) ?? .other
        }
        set {
            deductionType = newValue.rawValue
        }
    }
}
