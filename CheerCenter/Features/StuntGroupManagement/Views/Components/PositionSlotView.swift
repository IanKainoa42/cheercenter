import SwiftUI

struct PositionSlotView: View {
    let positionKey: String
    let positionName: String
    let iconName: String
    let color: Color
    let athlete: Athlete?

    private var isFilled: Bool {
        athlete != nil
    }

    private var isRequired: Bool {
        StuntPosition.all.first { $0.key == positionKey }?.isRequired ?? false
    }

    private var backgroundColor: Color {
        if isFilled {
            return color.opacity(0.1)
        } else if isRequired {
            return Color.red.opacity(0.1)
        } else {
            return Color.gray.opacity(0.05)
        }
    }

    private var borderColor: Color {
        if isFilled {
            return color.opacity(0.3)
        } else if isRequired {
            return Color.red.opacity(0.3)
        } else {
            return Color.gray.opacity(0.2)
        }
    }

    private var accessibilityLabelText: String {
        let status: String
        if let athlete = athlete {
            status = athlete.name ?? "Unknown"
        } else if isRequired {
            status = "Unassigned, required"
        } else {
            status = "Unassigned"
        }
        return "\(positionName): \(status)"
    }

    var body: some View {
        // Resolve athlete once to avoid repeated Core Data validation calls
        let currentAthlete = athlete
        let hasAthlete = currentAthlete != nil
        let isMissingRequired = !hasAthlete && isRequired

        return VStack(spacing: 4) {
            HStack {
                Image(systemName: hasAthlete ? iconName : (isMissingRequired ? "exclamationmark.circle" : "person.slash"))
                    .foregroundColor(hasAthlete ? color : (isMissingRequired ? .red : .secondary))
                    .font(.system(size: 16, weight: .medium))
                    .accessibilityHidden(true)

                Text(positionName)
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundColor(hasAthlete ? .primary : .secondary)

                Spacer()
            }

            if let athlete = currentAthlete {
                Text(AthleteNameFormatter.shortName(for: athlete))
                    .font(.caption2)
                    .foregroundColor(color)
                    .lineLimit(1)
            } else {
                if isRequired {
                    Text("Unassigned")
                        .font(.caption2)
                        .foregroundColor(.red)
                        .italic()
                } else {
                    Text("Unassigned")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding(.vertical, 6)
        .padding(.horizontal, 8)
        .background(
            RoundedRectangle(cornerRadius: AppConfiguration.UI.smallCornerRadius)
                .fill(backgroundColor)
        )
        .overlay(
            RoundedRectangle(cornerRadius: AppConfiguration.UI.smallCornerRadius)
                .stroke(borderColor, lineWidth: 1)
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityLabelText)
        .accessibilityAddTraits(.isStaticText)
    }
}
