import SwiftUI
import UIKit

struct BulkSelectionButton: View {
    var isAllSelected: Bool
    var showDeselectText: Bool = true
    var color: Color = AppConfiguration.Colors.primary
    var alignment: Alignment = .center
    var action: () -> Void

    var body: some View {
        Button(action: {
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            action()
        }) {
            Text(isAllSelected && showDeselectText ? "Deselect All" : "Select All")
                .font(.subheadline)
                .foregroundColor(color)
                .frame(minWidth: 44, minHeight: 44, alignment: alignment)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
