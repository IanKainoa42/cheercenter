//
//  ScoresheetCategoryCard.swift
//  CheerCenter
//
//  Created by Gemini on 1/18/26.
//

import SwiftUI

struct ScoresheetCategoryCard: View {
    let categoryData: ScoresheetCategoryData
    @Environment(\.colorScheme) var colorScheme

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header
            HStack(spacing: 10) {
                categoryIcon

                VStack(alignment: .leading, spacing: 2) {
                    Text(categoryData.type.displayName)
                        .font(.headline)

                    HStack(spacing: 8) {
                        Text(
                            "\(categoryData.skillCount) skill\(categoryData.skillCount == 1 ? "" : "s")"
                        )
                        .font(.caption)
                        .foregroundStyle(.secondary)

                        if categoryData.skillCount > 0 {
                            Text("•")
                                .foregroundStyle(.secondary)
                            Text(categoryData.participationLabel)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                Spacer()

                // Completion status badge
                if categoryData.allRequirementsMet {
                    completeBadge
                }
            }

            // Requirement Progress (from scoring engine)
            if !categoryData.requirementStatuses.isEmpty {
                requirementsSection
            }

            // Difficulty Tier Breakdown
            if categoryData.difficultyBreakdown.total > 0 {
                difficultyBreakdownView
            }

            // Skills List
            if categoryData.skills.isEmpty {
                Text("No skills in this category")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .italic()
                    .padding(.vertical, 8)
            } else {
                VStack(spacing: 6) {
                    ForEach(categoryData.skills, id: \.objectID) { skill in
                        skillRow(skill)
                    }
                }
            }
        }
        .padding()
        .background(cardBackground)
        .cornerRadius(AppConfiguration.UI.largeCardCornerRadius)
    }

    // MARK: - Components

    private var categoryIcon: some View {
        Circle()
            .fill(categoryData.type.accentColor.opacity(0.15))
            .frame(width: 44, height: 44)
            .overlay(
                Image(systemName: categoryData.type.iconName)
                    .font(.title3)
                    .foregroundStyle(categoryData.type.accentColor)
            )
    }

    private var completeBadge: some View {
        HStack(spacing: 4) {
            Image(systemName: "checkmark.circle.fill")
                .font(.caption2)
            Text("Complete")
                .font(.caption)
                .fontWeight(.medium)
        }
        .foregroundStyle(.green)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(
            Capsule()
                .fill(Color.green.opacity(0.15))
        )
    }

    private var requirementsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(Array(categoryData.requirementStatuses.enumerated()), id: \.offset) {
                _, status in
                requirementRow(status)
            }
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: AppConfiguration.UI.smallCornerRadius)
                .fill(Color.gray.opacity(0.08))
        )
    }

    private func requirementRow(_ status: QuantityStatus) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text("\(status.current)/\(status.required)")
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundStyle(status.isComplete ? .green : .primary)

                Text(status.label)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)

                Spacer()

                if status.isComplete {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.caption)
                        .foregroundStyle(.green)
                }
            }

            ProgressView(value: status.progress)
                .progressViewStyle(.linear)
                .tint(status.isComplete ? .green : categoryData.type.accentColor)
        }
    }

    private var difficultyBreakdownView: some View {
        HStack(spacing: 12) {
            if categoryData.difficultyBreakdown.eliteCount > 0 {
                tierBadge(
                    label: "Elite", count: categoryData.difficultyBreakdown.eliteCount,
                    color: .pink)
            }
            if categoryData.difficultyBreakdown.advancedCount > 0 {
                tierBadge(
                    label: "Advanced", count: categoryData.difficultyBreakdown.advancedCount,
                    color: .teal)
            }
            if categoryData.difficultyBreakdown.levelCount > 0 {
                tierBadge(
                    label: "Level", count: categoryData.difficultyBreakdown.levelCount, color: .gray
                )
            }
            Spacer()
        }
    }

    private func tierBadge(label: String, count: Int, color: Color) -> some View {
        HStack(spacing: 4) {
            Circle()
                .fill(color)
                .frame(width: 8, height: 8)
            Text("\(count) \(label)")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }

    private var cardBackground: some View {
        RoundedRectangle(cornerRadius: AppConfiguration.UI.largeCardCornerRadius)
            .fill(AppConfiguration.Colors.cardBackground)
            .shadow(color: AppConfiguration.UI.Shadow.color, radius: AppConfiguration.UI.Shadow.largeRadius, x: AppConfiguration.UI.Shadow.largeX, y: AppConfiguration.UI.Shadow.largeY)
    }

    @ViewBuilder
    private func skillRow(_ skill: Skill) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(skill.name ?? "Unnamed Skill")
                    .font(.subheadline)

                if let sectionName = skill.sectionName, !sectionName.isEmpty {
                    Text(sectionName)
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
            }

            Spacer()

            // Participation badge
            participationBadge(for: skill)

            // Difficulty badge
            if let difficulty = skill.difficulty, !difficulty.isEmpty {
                difficultyBadge(difficulty)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: AppConfiguration.UI.smallCornerRadius)
                .fill(categoryData.type.accentColor.opacity(0.06))
        )
    }

    private func participationBadge(for skill: Skill) -> some View {
        let count: Int
        let icon: String

        if categoryData.usesGroups {
            count = skill.stuntGroups?.count ?? 0
            icon = "person.3.fill"
        } else {
            count = skill.athletes?.count ?? 0
            icon = "person.fill"
        }

        return Group {
            if count > 0 {
                HStack(spacing: 3) {
                    Image(systemName: icon)
                        .font(.caption2)
                    Text("\(count)")
                        .font(.caption)
                }
                .foregroundStyle(categoryData.type.accentColor)
                .padding(.horizontal, 6)
                .padding(.vertical, 3)
                .background(
                    Capsule()
                        .fill(categoryData.type.accentColor.opacity(0.12))
                )
            }
        }
    }

    private func difficultyBadge(_ difficulty: String) -> some View {
        let tier = SkillTier.from(difficulty: difficulty)
        let color: Color = {
            switch tier {
            case .elite: return .pink
            case .advanced: return .teal
            case .level: return .gray
            }
        }()

        return Text(difficulty)
            .font(.caption2)
            .fontWeight(.medium)
            .foregroundStyle(color)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(
                Capsule()
                    .fill(color.opacity(0.12))
            )
    }
}

// MARK: - Preview

#Preview {
    let mockData = ScoresheetCategoryData(
        type: .stunts,
        skills: [],
        difficultyBreakdown: DifficultyBreakdown(),
        requirementStatuses: []
    )

    return ScoresheetCategoryCard(categoryData: mockData)
        .padding()
        .background(Color.gray.opacity(0.1))
}
