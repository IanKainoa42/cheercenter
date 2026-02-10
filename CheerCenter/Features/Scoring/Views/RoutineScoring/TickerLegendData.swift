import Foundation

struct TickerLegendEntry: Identifiable, Hashable {
    let abbreviation: String
    let title: String
    let description: String

    var id: String { abbreviation }

    var tooltipText: String {
        "\(abbreviation) - \(title). \(description)"
    }
}

enum TickerLegendData {
    static let categories: [TickerLegendEntry] = [
        TickerLegendEntry(
            abbreviation: "STNT",
            title: "Stunts",
            description: "Performances involving one or more bases supporting one or more top persons."
        ),
        TickerLegendEntry(
            abbreviation: "PYR",
            title: "Pyramid",
            description: "Connected stunts performing structures and transitions."
        ),
        TickerLegendEntry(
            abbreviation: "STUM",
            title: "Standing Tumbling",
            description: "Tumbling skills performed from a standing position."
        ),
        TickerLegendEntry(
            abbreviation: "RTUM",
            title: "Running Tumbling",
            description: "Tumbling skills performed from a running start."
        ),
        TickerLegendEntry(
            abbreviation: "TOSS",
            title: "Tosses",
            description: "A top person being thrown into the air by bases."
        ),
        TickerLegendEntry(
            abbreviation: "JMP",
            title: "Jumps",
            description: "Required jumps performed by the team."
        )
    ]

    static let metrics: [TickerLegendEntry] = [
        TickerLegendEntry(
            abbreviation: "DIFF",
            title: "Difficulty",
            description: "The baseline score based on the difficulty of skills performed."
        ),
        TickerLegendEntry(
            abbreviation: "DOD",
            title: "Degree of Difficulty",
            description: "Bonus points awarded for performing more difficult variations or combinations."
        ),
        TickerLegendEntry(
            abbreviation: "MP",
            title: "Max Participation",
            description: "Bonus points awarded when a sufficient number of athletes perform the skills."
        )
    ]

    static func category(for abbreviation: String) -> TickerLegendEntry? {
        categories.first { $0.abbreviation == abbreviation }
    }

    static func metric(for abbreviation: String) -> TickerLegendEntry? {
        metrics.first { $0.abbreviation == abbreviation }
    }
}
