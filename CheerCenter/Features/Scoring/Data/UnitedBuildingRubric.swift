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
        .init(athleteRange: 5...11,  majorityGroups: 1, mostGroups: 2, maxGroups: 3),
        .init(athleteRange: 12...17, majorityGroups: 2, mostGroups: 3, maxGroups: 4),
        .init(athleteRange: 18...22, majorityGroups: 3, mostGroups: 4, maxGroups: 5),
        .init(athleteRange: 23...30, majorityGroups: 4, mostGroups: 5, maxGroups: 6),
        .init(athleteRange: 31...38, majorityGroups: 5, mostGroups: 6, maxGroups: 7)
    ]

    static func row(forAthleteCount n: Int) -> StuntQuantityRow? {
        stuntQuantityTable.first { $0.athleteRange.contains(n) }
    }

    // MARK: - Pyramid Difficulty (skills & structures)

    struct PyramidDifficultyRequirement {
        let label: String          // "Low", "Mid", "High"
        let minScore: Double       // 2.5, 3.0, 3.5 etc if you want it
        let requiredSkills: Int    // 2 / 3 / 4 skills
        let requiredStructures: Int // always 2 in current rubric
    }

    static let pyramidRequirements: [PyramidDifficultyRequirement] = [
        .init(label: "Low",  minScore: 2.5, requiredSkills: 2, requiredStructures: 2),
        .init(label: "Mid",  minScore: 3.0, requiredSkills: 3, requiredStructures: 2),
        .init(label: "High", minScore: 3.5, requiredSkills: 4, requiredStructures: 2)
    ]
}
