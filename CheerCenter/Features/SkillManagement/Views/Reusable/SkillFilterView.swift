//
//  SkillFilterView.swift
//  CheerCenter
//
//  Created by Ian Richardson on 1/15/25.
//

import SwiftUI

/// Filter buttons UI for skill selection
struct SkillFilterView: View {
    @Binding var filterOptions: SkillFilterOptions
    var lockedFilters: Set<SkillFilterOptions.FilterType> = []

    var body: some View {
        VStack(spacing: 12) {
            // Difficulty Filters
            if !lockedFilters.contains(.difficultyLevel) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Difficulty")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .textCase(.uppercase)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(SkillFilterOptions.DifficultyFilter.allCases, id: \.self) {
                                filter in
                                FilterButton(
                                    title: filter.rawValue,
                                    isSelected: filterOptions.difficultyLevel == filter
                                ) {
                                    filterOptions.difficultyLevel = filter
                                }
                            }
                        }
                        .padding(.horizontal, 4)
                    }
                }
            }

            // Category Filters
            if !lockedFilters.contains(.category) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Category")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .textCase(.uppercase)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(SkillFilterOptions.CategoryFilter.allCases, id: \.self) { filter in
                                FilterButton(
                                    title: filter.rawValue,
                                    isSelected: filterOptions.category == filter
                                ) {
                                    filterOptions.category = filter
                                }
                            }
                        }
                        .padding(.horizontal, 4)
                    }
                }
            }

            // Style Filter
            if !lockedFilters.contains(.style) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Style")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .textCase(.uppercase)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(SkillFilterOptions.StyleFilter.allCases, id: \.self) { filter in
                                FilterButton(
                                    title: filter.rawValue,
                                    isSelected: filterOptions.style == filter
                                ) {
                                    filterOptions.style = filter
                                }
                            }
                        }
                        .padding(.horizontal, 4)
                    }
                }
            }

            // Tumbling Style Filter (Only visible when Tumbling category is selected)
            if (filterOptions.category == .standingTumbling
                || filterOptions.category == .runningTumbling)
                && !lockedFilters.contains(.tumblingStyle) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Tumbling Type")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .textCase(.uppercase)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(SkillFilterOptions.TumblingStyle.allCases, id: \.self) {
                                filter in
                                FilterButton(
                                    title: filter.rawValue,
                                    isSelected: filterOptions.tumblingStyle == filter
                                ) {
                                    filterOptions.tumblingStyle = filter
                                }
                            }
                        }
                        .padding(.horizontal, 4)
                    }
                }
            }
        }
        .padding(.vertical, 8)
    }
}

// MARK: - Filter Button

private struct FilterButton: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline)
                .fontWeight(isSelected ? .semibold : .regular)
                .foregroundColor(isSelected ? .white : .primary)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: AppConfiguration.UI.smallCornerRadius)
                        .fill(isSelected ? AppConfiguration.Colors.primary : Color(.systemGray5))
                )
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : [.isButton])
    }
}

// MARK: - Preview

#Preview {
    SkillFilterView(filterOptions: .constant(SkillFilterOptions()))
        .padding()
}
