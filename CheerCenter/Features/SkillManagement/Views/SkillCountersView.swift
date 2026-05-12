import Foundation
import SwiftUI
// CategorySkillCount is now defined in SkillCountingModels.swift
// MARK: - Shared Layout Constants
private enum SharedLayout {
    static let horizontalPadding: CGFloat = 16
    static let verticalPadding: CGFloat = 12
    static let spacing: CGFloat = 8
    static let headerSpacing: CGFloat = 12
    static let badgeSize: CGFloat = 20
    static let badgeSpacing: CGFloat = 2
    static let detailSpacing: CGFloat = 4
    static let iconSize: CGFloat = 40
    static let emptyVerticalPadding: CGFloat = 32
    static let textSpacing: CGFloat = 4
    static let badgeHStackSpacing: CGFloat = 12
    static let detailHStackSpacing: CGFloat = 20
    static let expandedVStackSpacing: CGFloat = 8
    static let cornerRadius: CGFloat = AppConfiguration.UI.mediumCornerRadius
}
/// View component for displaying skill counts by category and difficulty level
struct SkillCountersView: View {
    let skillCounts: [CategorySkillCount]
    @State private var expandedCategories: Set<String> = []
    var body: some View {
        VStack(alignment: .leading, spacing: SharedLayout.headerSpacing) {
            Text("Skill Instance Breakdown")
                .font(.headline)
                .padding(.horizontal)
            if skillCounts.isEmpty {
                EmptyStateView(
                    systemImage: "list.bullet.rectangle",
                    title: "No Skills Added",
                    message: "Add skills to your routine to see skill instance breakdown by category and difficulty level."
                )
            } else {
                VStack(spacing: SharedLayout.spacing) {
                    ForEach(skillCounts) { categoryCount in
                        CategorySkillCounterView(
                            categoryCount: categoryCount,
                            isExpanded: expandedCategories.contains(categoryCount.categoryName)
                        ) {
                            toggleExpansion(for: categoryCount.categoryName)
                        }
                    }
                }
                .padding(.horizontal)
            }
        }
    }
    private func toggleExpansion(for categoryName: String) {
        withAnimation(.easeInOut(duration: 0.2)) {
            expandedCategories.formSymmetricDifference([categoryName])
        }
    }
}
// MARK: - Difficulty Configuration
private struct DifficultyLevel {
    let count: Int
    let name: String
    let color: Color
}
/// Individual category skill counter view
struct CategorySkillCounterView: View {
    let categoryCount: CategorySkillCount
    let isExpanded: Bool
    let onTap: () -> Void
    // MARK: - Difficulty Level Configuration
    private var difficultyLevels: [DifficultyLevel] {
        [
            DifficultyLevel(count: categoryCount.levelAppropriate, name: "Level Appropriate", color: AppConfiguration.Colors.primary),
            DifficultyLevel(count: categoryCount.advanced, name: "Advanced", color: .orange),
            DifficultyLevel(count: categoryCount.elite, name: "Elite", color: .red),
        ]
    }
    var body: some View {
        VStack(spacing: 0) {
            // Category header
            Button(action: onTap) {
                HStack {
                    VStack(alignment: .leading, spacing: SharedLayout.textSpacing) {
                        Text(categoryCount.categoryName)
                            .font(.subheadline)
                            .fontWeight(.semibold)
                            .foregroundColor(.primary)
                        Text("\(categoryCount.total) skill instances")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                    HStack(spacing: SharedLayout.badgeHStackSpacing) {
                        // Quick stats
                        ForEach(difficultyLevels.indices, id: \.self) { index in
                            let level = difficultyLevels[index]
                            SkillCountBadge(
                                count: level.count,
                                level: level.name,
                                color: level.color
                            )
                        }
                    }
                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .accessibilityHidden(true)
                }
                .padding(.horizontal, SharedLayout.horizontalPadding)
                .padding(.vertical, SharedLayout.verticalPadding)
                .background(
                    RoundedRectangle(cornerRadius: SharedLayout.cornerRadius)
                        .fill(Color.gray.opacity(0.1))
                )
            }
            .buttonStyle(PlainButtonStyle())
            .accessibilityElement(children: .combine)
            .accessibilityValue(isExpanded ? "Expanded" : "Collapsed")
            .accessibilityHint("Toggles details")
            .accessibilityAddTraits(isExpanded ? [.isButton, .isSelected] : [.isButton])
            // Expanded details
            if isExpanded {
                VStack(spacing: SharedLayout.expandedVStackSpacing) {
                    Divider()
                        .padding(.horizontal, SharedLayout.horizontalPadding)
                    HStack(spacing: SharedLayout.detailHStackSpacing) {
                        ForEach(difficultyLevels.indices, id: \.self) { index in
                            let level = difficultyLevels[index]
                            SkillDetailView(
                                count: level.count,
                                level: level.name,
                                color: level.color
                            )
                        }
                    }
                    .padding(.horizontal, SharedLayout.horizontalPadding)
                    .padding(.bottom, SharedLayout.verticalPadding)
                }
                // Combined transition: fade in/out with upward slide motion for smooth expansion/collapse
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
    }
}
/// Badge showing skill count for a specific level
struct SkillCountBadge: View {
    let count: Int
    let level: String
    let color: Color
    var body: some View {
        VStack(spacing: SharedLayout.badgeSpacing) {
            Text("\(count)")
                .font(.caption)
                .fontWeight(.bold)
                .foregroundColor(.white)
                .frame(minWidth: SharedLayout.badgeSize, minHeight: SharedLayout.badgeSize)
                .background(
                    Circle()
                        .fill(color)
                )
            Text(level)
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(count) \(level.lowercased()) skill instances")
    }
}
/// Detailed view for expanded skill counts
struct SkillDetailView: View {
    let count: Int
    let level: String
    let color: Color
    var body: some View {
        VStack(spacing: SharedLayout.detailSpacing) {
            Text("\(count)")
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(color)
            Text(level)
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
            Text("instances")
                .font(.caption2)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(count) \(level.lowercased()) skill instances")
    }
}
// MARK: - Preview
struct SkillCountersView_Previews: PreviewProvider {
    static var previews: some View {
        // Optimized preview data - reduced to 4 categories for faster loading
        let sampleCounts = [
            CategorySkillCount(
                categoryName: "Stunt",
                levelAppropriate: 8,
                advanced: 4,
                elite: 2
            ),
            CategorySkillCount(
                categoryName: "Standing Tumbling",
                levelAppropriate: 12,
                advanced: 6,
                elite: 3
            ),
            CategorySkillCount(
                categoryName: "Running Tumbling",
                levelAppropriate: 8,
                advanced: 4,
                elite: 2
            ),
            CategorySkillCount(
                categoryName: "Jump",
                levelAppropriate: 4,
                advanced: 2,
                elite: 0
            ),
        ]
        ScrollView {
            SkillCountersView(skillCounts: sampleCounts)
        }
        .padding()
    }
}
