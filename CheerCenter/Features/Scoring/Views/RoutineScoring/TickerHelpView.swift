import SwiftUI

struct TickerHelpView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationView {
            List {
                SwiftUI.Section(header: Text("Categories")) {
                    ForEach(TickerLegendData.categories) { entry in
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text(entry.abbreviation)
                                    .font(.headline.monospaced())
                                    .fontWeight(.bold)
                                    .foregroundColor(.blue)
                                    .frame(width: 60, alignment: .leading)

                                Text(entry.title)
                                    .font(.headline)
                            }

                            Text(entry.description)
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                                .padding(.leading, 60) // Align with title
                        }
                        .padding(.vertical, 4)
                    }
                }

                SwiftUI.Section(header: Text("Scoring Metrics")) {
                    ForEach(TickerLegendData.metrics) { entry in
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text(entry.abbreviation)
                                    .font(.headline.monospaced())
                                    .fontWeight(.bold)
                                    .foregroundColor(.orange)
                                    .frame(width: 60, alignment: .leading)

                                Text(entry.title)
                                    .font(.headline)
                            }

                            Text(entry.description)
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
