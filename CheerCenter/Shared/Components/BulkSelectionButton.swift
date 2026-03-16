import SwiftUI
import UIKit

/// Standardized component for "Select All" / "Deselect All" bulk selection actions.
/// Ensures consistent typography, minimum 44x44 tap targets, and haptic feedback.
struct BulkSelectionButton: View {
    let isAllSelected: Bool
    let action: () -> Void
    var countText: String? = nil
    var color: Color = AppConfiguration.Colors.primary
    var alignment: Alignment = .center
    var systemImage: String? = nil

    var body: some View {
        Button(action: {
            let generator = UIImpactFeedbackGenerator(style: .medium)
            generator.impactOccurred()
            action()
        }) {
            if let systemImage = systemImage {
                Label(
                    countText != nil ? (isAllSelected ? "Deselect All (\(countText!))" : "Select All (\(countText!))") : (isAllSelected ? "Deselect All" : "Select All"),
                    systemImage: systemImage
                )
                .font(.subheadline)
                .foregroundColor(color)
                .frame(minWidth: 44, minHeight: 44, alignment: alignment)
                .contentShape(Rectangle())
            } else {
                Text(countText != nil ? (isAllSelected ? "Deselect All (\(countText!))" : "Select All (\(countText!))") : (isAllSelected ? "Deselect All" : "Select All"))
                    .font(.subheadline)
                    .foregroundColor(color)
                    .frame(minWidth: 44, minHeight: 44, alignment: alignment)
                    .contentShape(Rectangle())
            }
        }
        .buttonStyle(.plain)
    }
}
