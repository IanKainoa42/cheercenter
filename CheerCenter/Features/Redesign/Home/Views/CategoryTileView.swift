import SwiftUI

struct CategoryTileView: View {
    let displayName: String
    let color: Color
    let value: String
    let detail: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(displayName.uppercased())
                .font(.system(size: 10, weight: .semibold))
                .foregroundColor(RedesignColors.textSecondary)
                .kerning(0.5)
                .lineLimit(1)

            Text(value)
                .font(.system(size: 26, weight: .bold, design: .rounded))
                .foregroundColor(color)

            if let detail {
                Text(detail)
                    .font(.system(size: 11))
                    .foregroundColor(RedesignColors.textTertiary)
                    .lineLimit(1)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RedesignColors.cardBackground)
        .cornerRadius(12)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(detail != nil ? "\(displayName): \(value), \(detail!)" : "\(displayName): \(value)")
    }
}
