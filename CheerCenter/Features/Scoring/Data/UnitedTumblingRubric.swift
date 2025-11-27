import Foundation

/// Defines the "United Scoring System" rubric for Tumbling and Jumps.
struct UnitedTumblingRubric {

    // MARK: - Tumbling & Jump Quantity Chart

    struct QuantityRow {
        let athleteRange: ClosedRange<Int>
        let majority: Int
        let most: Int
        let max: Int
    }

    static let quantityTable: [QuantityRow] = [
        .init(athleteRange: 5...11, majority: 5, most: 6, max: 10),
        .init(athleteRange: 12...17, majority: 6, most: 7, max: 12),
        .init(athleteRange: 18...22, majority: 9, most: 10, max: 18),
        .init(athleteRange: 23...30, majority: 11, most: 12, max: 22),
        .init(athleteRange: 31...38, majority: 15, most: 16, max: 30),
    ]

    static func row(forAthleteCount n: Int) -> QuantityRow? {
        quantityTable.first { $0.athleteRange.contains(n) }
    }
}
