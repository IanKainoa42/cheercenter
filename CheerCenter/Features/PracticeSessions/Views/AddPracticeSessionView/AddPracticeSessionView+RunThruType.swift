import SwiftUI

struct AddPracticeSessionViewRunThruType: View {
    @Binding var runThruType: RunThruType
    let availableSections: [String]
    @Binding var selectedSections: Set<String>
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Run-thru Type")
                .font(.subheadline)
                .fontWeight(.medium)
            Picker("Type", selection: $runThruType) {
                ForEach(RunThruType.allCases) { type in
                    Text(type.rawValue).tag(type)
                }
            }
            .pickerStyle(SegmentedPickerStyle())
        }
    }
}
