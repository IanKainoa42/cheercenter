import SwiftUI

struct AddPracticeSessionViewRunThruType: View {
    @Binding var runThruType: RunThruType
    let availableSections: [String]
    @Binding var selectedSections: Set<String>

    var body: some View {
        RunThruTypeSelectionView(
            runThruType: $runThruType,
            availableSections: availableSections,
            selectedSections: $selectedSections
        )
    }
}

// Preview removed due to iOS version compatibility
