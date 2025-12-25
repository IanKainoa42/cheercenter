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
    
    var body: some View {
        VStack(spacing: 12) {
            // Difficulty Filters
            VStack(alignment: .leading, spacing: 8) {
                Text("Difficulty")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .textCase(.uppercase)
                
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(SkillFilterOptions.DifficultyFilter.allCases, id: \.self) { filter in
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
            
            // Category Filters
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
            
            // Release Style Filter
            VStack(alignment: .leading, spacing: 8) {
                Text("Release Style")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .textCase(.uppercase)
                
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(SkillFilterOptions.ReleaseFilter.allCases, id: \.self) { filter in
                            FilterButton(
                                title: filter.rawValue,
                                isSelected: filterOptions.releaseStyle == filter
                            ) {
                                filterOptions.releaseStyle = filter
                            }
                        }
                    }
                    .padding(.horizontal, 4)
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
                    RoundedRectangle(cornerRadius: 8)
                        .fill(isSelected ? Color.blue : Color(.systemGray5))
                )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Preview

#Preview {
    SkillFilterView(filterOptions: .constant(SkillFilterOptions()))
        .padding()
}

