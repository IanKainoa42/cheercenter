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
                BrandIconView(icon: entry.category.type.brandIcon, size: 14)
                Text(entry.category.shortName)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(BrandIconColor.token)
            }

            Text("\(entry.total)")
                .font(.headline.monospacedDigit())
                .foregroundStyle(BrandIconColor.token)
        }
        .padding(.vertical, 10)
        .padding(.horizontal, 14)
        .background(
            RoundedRectangle(cornerRadius: AppConfiguration.UI.mediumCornerRadius, style: .continuous)
                .fill(AppConfiguration.Colors.tertiaryBackground)
        )
    }
}
