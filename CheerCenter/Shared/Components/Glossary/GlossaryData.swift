import Foundation

struct GlossaryEntry: Identifiable, Hashable {
    let abbreviation: String
    let title: String
    let description: String

    var id: String { abbreviation }

    var tooltipText: String {
        "\(abbreviation) - \(title). \(description)"
    }
}

enum GlossaryData {
    static let categories: [GlossaryEntry] = [
        GlossaryEntry(
            abbreviation: "STNT",
            title: "Stunts",
            description: "Performances involving one or more bases supporting one or more top persons."
        ),
        GlossaryEntry(
            abbreviation: "PYR",
            title: "Pyramid",
            description: "Connected stunts performing structures and transitions."
        ),
        GlossaryEntry(
            abbreviation: "STUM",
            title: "Standing Tumbling",
            description: "Tumbling skills performed from a standing position."
        ),
        GlossaryEntry(
            abbreviation: "RTUM",
            title: "Running Tumbling",
            description: "Tumbling skills performed from a running start."
        ),
        GlossaryEntry(
            abbreviation: "TOSS",
            title: "Tosses",
            description: "A top person being thrown into the air by bases."
        ),
        GlossaryEntry(
            abbreviation: "JMP",
            title: "Jumps",
            description: "Required jumps performed by the team."
        )
    ]

    static let metrics: [GlossaryEntry] = [
        GlossaryEntry(
            abbreviation: "DIFF",
            title: "Difficulty",
            description: "The baseline score based on the difficulty level of skills performed."
        ),
        GlossaryEntry(
            abbreviation: "DOD",
            title: "Degree of Difficulty",
            description: "Bonus points awarded for performing more difficult variations or combinations of skills."
        ),
        GlossaryEntry(
            abbreviation: "MP",
            title: "Max Participation",
            description: "Bonus points awarded when a sufficient number of athletes or groups perform the skills."
        )
    ]

    static func category(for abbreviation: String) -> GlossaryEntry? {
        categories.first { $0.abbreviation == abbreviation }
    }

    static func metric(for abbreviation: String) -> GlossaryEntry? {
        metrics.first { $0.abbreviation == abbreviation }
    }
}
