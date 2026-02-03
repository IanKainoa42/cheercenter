import SwiftUI

struct TickerHelpView: View {
    @Environment(\.dismiss) private var dismiss

    private let categories = [
        ("STNT", "Stunts", "Performances involving one or more bases supporting one or more top persons."),
        ("PYR", "Pyramid", "Connected stunts performing structures and transitions."),
        ("STUM", "Standing Tumbling", "Tumbling skills performed from a standing position."),
        ("RTUM", "Running Tumbling", "Tumbling skills performed from a running start."),
        ("TOSS", "Tosses", "A top person being thrown into the air by bases."),
        ("JMP", "Jumps", "Required jumps performed by the team.")
    ]

    private let metrics = [
        ("DIFF", "Difficulty", "The baseline score based on the difficulty of skills performed."),
        ("DOD", "Degree of Difficulty", "Bonus points awarded for performing more difficult variations or combinations."),
        ("MP", "Max Participation", "Bonus points awarded when a sufficient number of athletes perform the skills.")
    ]

    var body: some View {
        NavigationView {
            List {
                SwiftUI.Section(header: Text("Categories")) {
                    ForEach(categories, id: \.0) { abbreviation, title, description in
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text(abbreviation)
                                    .font(.headline.monospaced())
                                    .fontWeight(.bold)
                                    .foregroundColor(.blue)
                                    .frame(width: 60, alignment: .leading)

                                Text(title)
                                    .font(.headline)
                            }

                            Text(description)
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                                .padding(.leading, 60) // Align with title
                        }
                        .padding(.vertical, 4)
                    }
                }

                SwiftUI.Section(header: Text("Scoring Metrics")) {
                    ForEach(metrics, id: \.0) { abbreviation, title, description in
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text(abbreviation)
                                    .font(.headline.monospaced())
                                    .fontWeight(.bold)
                                    .foregroundColor(.orange)
                                    .frame(width: 60, alignment: .leading)

                                Text(title)
                                    .font(.headline)
                            }

                            Text(description)
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                                .padding(.leading, 60)
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
            .navigationTitle("Score Explanations")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
}

#Preview {
    TickerHelpView()
}
