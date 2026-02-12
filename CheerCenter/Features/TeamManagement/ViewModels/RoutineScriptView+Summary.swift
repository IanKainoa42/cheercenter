import SwiftUI

struct RoutineScriptCategorySummaryRow: View {
    let totals: [RoutineScriptCategoryTotal]

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                ForEach(totals) { entry in
                    RoutineScriptCategoryPill(entry: entry)
                }
            }
            .padding(.vertical, 4)
        }
    }
}

private struct RoutineScriptCategoryPill: View {
    let entry: RoutineScriptCategoryTotal

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                Image(systemName: entry.category.symbolName)
                    .font(.caption)
                Text(entry.category.shortName)
                    .font(.caption.weight(.medium))
            }
            .foregroundColor(entry.category.accentColor)

            Text("\(entry.total)")
                .font(.headline.monospacedDigit())
        }
        .padding(.vertical, 10)
        .padding(.horizontal, 14)
        .background(
            RoundedRectangle(cornerRadius: AppConfiguration.UI.mediumCornerRadius, style: .continuous)
                .fill(entry.category.accentColor.opacity(0.15))
        )
    }
}
