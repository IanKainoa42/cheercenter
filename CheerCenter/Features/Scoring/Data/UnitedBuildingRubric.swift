import Foundation

/// Defines the "United Scoring System" rubric for building skills.
/// This includes Stunt Quantity, Pyramid Difficulty, and other readiness checks.
struct UnitedBuildingRubric {

    // MARK: - Stunt Quantity (Building Quantity Chart)

    struct StuntQuantityRow {
        let athleteRange: ClosedRange<Int>
        let majorityGroups: Int
        let mostGroups: Int
        let maxGroups: Int
    }

    static let stuntQuantityTable: [StuntQuantityRow] = [
        .init(athleteRange: 5...11, majorityGroups: 1, mostGroups: 2, maxGroups: 3),
        .init(athleteRange: 12...17, majorityGroups: 2, mostGroups: 3, maxGroups: 4),
        .init(athleteRange: 18...22, majorityGroups: 3, mostGroups: 4, maxGroups: 5),
        .init(athleteRange: 23...30, majorityGroups: 4, mostGroups: 5, maxGroups: 6),
        .init(athleteRange: 31...38, majorityGroups: 5, mostGroups: 6, maxGroups: 7),
    ]

    static func row(forAthleteCount n: Int) -> StuntQuantityRow? {
        stuntQuantityTable.first { $0.athleteRange.contains(n) }
    }

    // MARK: - Toss Quantity

    struct TossQuantityRow {
        let athleteRange: ClosedRange<Int>
        let majorityGroups: Int  // "Majority" of team (50% + 1)
    }

    static let tossQuantityTable: [TossQuantityRow] = [
        .init(athleteRange: 5...11, majorityGroups: 1),  // Majority of 5-11 is 3-6 athletes -> ~1 group
        .init(athleteRange: 12...17, majorityGroups: 2),  // Majority of 12-17 is 7-9 athletes -> ~2 groups
        .init(athleteRange: 18...22, majorityGroups: 3),  // Majority of 18-22 is 10-12 athletes -> ~3 groups
        .init(athleteRange: 23...30, majorityGroups: 4),  // Majority of 23-30 is 12-16 athletes -> ~3-4 groups?
        // Let's verify "Majority" calculation:
        // Majority = (TeamSize / 2) + 1
        // 5 athletes -> 3 athletes. 1 group (4-5 ppl) covers it.
        // 22 athletes -> 12 athletes. 3 groups (12-15 ppl) covers it.
        // 30 athletes -> 16 athletes. 4 groups (16-20 ppl) covers it.
        // 38 athletes -> 20 athletes. 5 groups (20-25 ppl) covers it.
        .init(athleteRange: 31...38, majorityGroups: 5),
    ]

    static func tossRow(forAthleteCount n: Int) -> TossQuantityRow? {
        tossQuantityTable.first { $0.athleteRange.contains(n) }
    }

    // MARK: - Pyramid Difficulty (skills & structures)

    struct PyramidDifficultyRequirement {
        let label: String  // "Low", "Mid", "High"
        let minScore: Double  // 2.5, 3.0, 3.5 etc if you want it
        let requiredSkills: Int  // 2 / 3 / 4 skills
        let requiredStructures: Int  // always 2 in current rubric
    }

    static let pyramidRequirements: [PyramidDifficultyRequirement] = [
        .init(label: "Low", minScore: 2.5, requiredSkills: 2, requiredStructures: 2),
        .init(label: "Mid", minScore: 3.0, requiredSkills: 3, requiredStructures: 2),
        .init(label: "High", minScore: 3.5, requiredSkills: 4, requiredStructures: 2),
    ]
}
