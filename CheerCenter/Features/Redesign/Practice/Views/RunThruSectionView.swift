import SwiftUI

struct RunThruSectionView: View {
    let section: RunThruSection
    let onTapTarget: (MistakeTarget) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            // Section header
            HStack(spacing: 8) {
                Circle()
                    .fill(section.isClean ? RedesignColors.hit : RedesignColors.mistake)
                    .frame(width: 8, height: 8)

                Text(section.name)
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(RedesignColors.textPrimary)

                Spacer()

                if !section.isClean {
                    Text("\(section.mistakes.count)")
                        .font(.caption.weight(.bold))
                        .foregroundColor(RedesignColors.mistake)
                }
            }

            // Target chips — adaptive grid
            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: 80))],
                alignment: .leading,
                spacing: 8
            ) {
                ForEach(section.targets) { target in
                    TargetChipView(
                        target: target,
                        mistake: section.mistake(for: target),
                        onTap: { onTapTarget(target) }
                    )
                }
            }
        }
        .padding(14)
        .background(RedesignColors.cardBackground)
        .cornerRadius(12)
    }
}

// MARK: - Target Chip

private struct TargetChipView: View {
    let target: MistakeTarget
    let mistake: LoggedMistake?
    let onTap: () -> Void

    private var hasMistake: Bool { mistake != nil }

    private var chipLabel: String {
        guard let mistake else { return target.name }
        switch mistake.type {
        case .bobble:   return "\(target.name) · bobble"
        case .fall:     return "\(target.name) · fall"
        case .majorFall: return "\(target.name) · major"
        }
    }

    var body: some View {
        Button(action: onTap) {
            Text(chipLabel)
                .font(.caption.weight(.medium))
                .foregroundColor(hasMistake ? RedesignColors.mistake : RedesignColors.textPrimary)
                .lineLimit(1)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(
                    hasMistake
                        ? RedesignColors.mistake.opacity(0.15)
                        : RedesignColors.background
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(
                            hasMistake ? RedesignColors.mistake : RedesignColors.textTertiary.opacity(0.4),
                            lineWidth: 1
                        )
                )
                .cornerRadius(8)
        }
        .buttonStyle(.plain)
    }
}
