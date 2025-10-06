import SwiftUI

struct AddPracticeSessionViewRunThruType: View {
    @Binding var runThruType: RunThruType
    let availableSections: [String]
    @Binding var selectedSections: Set<String>

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Run-thru Type")
                .font(.title2)
                .fontWeight(.semibold)

            Picker("Run-thru Type", selection: $runThruType) {
                ForEach(RunThruType.allCases, id: \.self) { t in
                    Text(t.rawValue).tag(t)
                }
            }
            .pickerStyle(.segmented)

            if runThruType == .sectionsSelect {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Select Sections")
                        .font(.subheadline)
                        .foregroundColor(.secondary)

                    if availableSections.isEmpty {
                        Text("No sections in this routine yet.")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    } else {
                        let columns = [GridItem(.flexible()), GridItem(.flexible())]
                        LazyVGrid(columns: columns, spacing: 8) {
                            ForEach(availableSections, id: \.self) { section in
                                Toggle(isOn: Binding(
                                    get: { selectedSections.contains(section) },
                                    set: { newValue in
                                        if newValue { selectedSections.insert(section) }
                                        else { selectedSections.remove(section) }
                                    }
                                )) {
                                    Text(section)
                                }
                                .toggleStyle(.switch)
                            }
                        }
                    }
                }
            }
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(UIColor.secondarySystemBackground))
        )
    }
}

#Preview("Run-thru Type Selector") {
    @State var rtt: RunThruType = .fullOut
    @State var selections: Set<String> = []
    return AddPracticeSessionViewRunThruType(
        runThruType: $rtt,
        availableSections: ["Standing Tumbling", "Running Tumbling", "Stunts", "Pyramid"],
        selectedSections: $selections
    )
    .padding()
}

