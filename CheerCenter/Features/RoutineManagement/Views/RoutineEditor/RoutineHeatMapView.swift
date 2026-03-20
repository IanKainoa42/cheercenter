//
//  RoutineHeatMapView.swift
//  CheerCenter
//
//  Created by Ian Richardson on 2/2/26.
//

import SwiftUI

/// A mini-map showing the routine structure with color-coded skills based on performance
struct RoutineHeatMapView: View {
    let sectionOrder: [Int16]
    let groupedSkills: [Int16: [Skill]]
    let skillViewModel: SkillViewModel
    let onSkillTapped: (Skill) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Header
            VStack(alignment: .leading, spacing: 4) {
                Text("Performance Overview")
                    .font(.headline)
                    .foregroundColor(.primary)

                Text("Tap a skill to view details")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            // Legend
            legendView

            Divider()

            // Heat map content
            if sectionOrder.isEmpty {
                Spacer()
                CompactEmptyStateView(
                    message: "No sections in routine yet. Add skills to see performance data.",
                    systemImage: "square.grid.3x3",
                    style: .card
                )
                Spacer()
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        ForEach(sectionOrder, id: \.self) { sectionOrder in
                            sectionRow(for: sectionOrder)
                        }
                    }
                    .padding(.bottom, 16)
                }
            }
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    // MARK: - Legend

    private var legendView: some View {
        HStack(spacing: 16) {
            legendItem(color: AppConfiguration.Colors.success, label: "90%+")
            legendItem(color: AppConfiguration.Colors.info, label: "70-89%")
            legendItem(color: AppConfiguration.Colors.warning, label: "50-69%")
            legendItem(color: AppConfiguration.Colors.error, label: "<50%")
            legendItem(color: Color.gray.opacity(0.3), label: "No data")
        }
        .font(.caption2)
    }

    private func legendItem(color: Color, label: String) -> some View {
        HStack(spacing: 4) {
            RoundedRectangle(cornerRadius: AppConfiguration.UI.smallCornerRadius / 4)
                .fill(color)
                .frame(width: 12, height: 12)
            Text(label)
                .foregroundColor(.secondary)
        }
    }

    // MARK: - Section Row

    private func sectionRow(for section: Int16) -> some View {
        let skills = groupedSkills[section] ?? []
        let sectionName = skills.first?.sectionName ?? "Section \(section)"

        return VStack(alignment: .leading, spacing: 6) {
            // Section header with aggregate stats
            HStack {
                Text(sectionName)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(.primary)

                Spacer()

                // Section hit rate
                let sectionStats = calculateSectionStats(skills: skills)
                if sectionStats.hasData {
                    Text("\(Int(sectionStats.hitRate * 100))%")
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundColor(hitRateColor(sectionStats.hitRate))
                }
            }

            // Skills grid
            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: 60, maximum: 100), spacing: 6)],
                spacing: 6
            ) {
                ForEach(skills, id: \.objectID) { skill in
                    skillCell(skill)
                }
            }
        }
        .padding(AppConfiguration.UI.smallPadding)
        .background(
            RoundedRectangle(cornerRadius: AppConfiguration.UI.smallCornerRadius)
                .fill(Color(uiColor: .secondarySystemBackground))
        )
    }

    // MARK: - Skill Cell

    private func skillCell(_ skill: Skill) -> some View {
        let summary = skillViewModel.aggregatedPerformanceSummary(for: skill)
        let hitRate = summary.hasData ? summary.hitRate : nil

        return Button {
            onSkillTapped(skill)
        } label: {
            VStack(spacing: 2) {
                // Skill indicator
                RoundedRectangle(cornerRadius: AppConfiguration.UI.smallCornerRadius / 2)
                    .fill(cellColor(for: hitRate))
                    .frame(height: 24)
                    .overlay(
                        Group {
                            if let rate = hitRate {
                                Text("\(Int(rate * 100))")
                                    .font(.caption2)
                                    .fontWeight(.bold)
                                    .foregroundColor(.white)
                            } else {
                                Text("--")
                                    .font(.caption2)
                                    .foregroundColor(.white.opacity(0.7))
                            }
                        }
                    )

                // Skill name (truncated)
                Text(skill.name ?? "Skill")
                    .font(.system(size: 9))
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
                    .foregroundColor(.secondary)
                    .frame(height: 24)
            }
        }
        .buttonStyle(.plain)
    }

    // MARK: - Helpers

    private func cellColor(for hitRate: Double?) -> Color {
        guard let rate = hitRate else {
            return Color.gray.opacity(0.3)
        }

        switch rate {
        case 0.9...:
            return AppConfiguration.Colors.success
        case 0.7..<0.9:
            return AppConfiguration.Colors.info
        case 0.5..<0.7:
            return AppConfiguration.Colors.warning
        default:
            return AppConfiguration.Colors.error
        }
    }

    private func hitRateColor(_ rate: Double) -> Color {
        switch rate {
        case 0.9...:
            return AppConfiguration.Colors.success
        case 0.7..<0.9:
            return AppConfiguration.Colors.info
        case 0.5..<0.7:
            return AppConfiguration.Colors.warning
        default:
            return AppConfiguration.Colors.error
        }
    }

    private struct SectionStats {
        let hitRate: Double
        let totalAttempts: Int
        let hasData: Bool
    }

    private func calculateSectionStats(skills: [Skill]) -> SectionStats {
        var totalHits = 0
        var totalAttempts = 0

        for skill in skills {
            let summary = skillViewModel.aggregatedPerformanceSummary(for: skill)
            if summary.hasData {
                totalHits += summary.hitCount
                totalAttempts += summary.totals.attempts
            }
        }

        guard totalAttempts > 0 else {
            return SectionStats(hitRate: 0, totalAttempts: 0, hasData: false)
        }

        return SectionStats(
            hitRate: Double(totalHits) / Double(totalAttempts),
            totalAttempts: totalAttempts,
            hasData: true
        )
    }
}
