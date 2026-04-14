import CheerRulesKit
import SwiftUI

struct MistakeSheetView: View {
    let targetName: String
    let onSelect: (PerformanceStatus) -> Void
    let onCancel: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            // Header
            Text(targetName)
                .font(.headline)
                .foregroundColor(RedesignColors.textPrimary)
                .padding(.top, 20)

            Text("What happened?")
                .font(.subheadline)
                .foregroundColor(RedesignColors.textSecondary)

            // Mistake type buttons
            VStack(spacing: 12) {
                mistakeButton(
                    type: .buildingBobble,
                    label: "Bobble",
                    symbol: "arrow.up.arrow.down",
                    color: RedesignColors.warning
                )
                mistakeButton(
                    type: .buildingFall,
                    label: "Fall",
                    symbol: "arrow.down",
                    color: RedesignColors.textPrimary
                )
                mistakeButton(
                    type: .majorBuildingFall,
                    label: "Major",
                    symbol: "exclamationmark.triangle.fill",
                    color: RedesignColors.mistake
                )
            }
            .padding(.horizontal)

            // Cancel
            Button(action: onCancel) {
                Text("Cancel")
                    .font(.subheadline)
                    .foregroundColor(RedesignColors.textSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
            }
            .padding(.horizontal)
            .padding(.bottom, 8)
        }
        .background(RedesignColors.cardBackground)
    }

    @ViewBuilder
    private func mistakeButton(
        type: PerformanceStatus,
        label: String,
        symbol: String,
        color: Color
    ) -> some View {
        Button {
            onSelect(type)
        } label: {
            HStack(spacing: 12) {
                Image(systemName: symbol)
                    .font(.body.weight(.semibold))
                    .foregroundColor(color)
                    .frame(width: 24)
                Text(label)
                    .font(.body.weight(.semibold))
                    .foregroundColor(color)
                Spacer()
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 14)
            .background(color.opacity(0.12))
            .cornerRadius(12)
        }
    }
}
