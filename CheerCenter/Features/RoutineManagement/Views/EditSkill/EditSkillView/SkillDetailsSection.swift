//
//  SkillDetailsSection.swift
//  CheerCenter
//
//  Created by Ian Richardson on 1/9/26.
//

import CoreData
import SwiftUI

/// Section displaying read-only skill details with editable category
struct EditSkillDetailsSection: View {
    let skill: Skill
    let onUpdateCategory: (String) -> Void

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Text("Skill Details")
                    .font(.headline)
                    .foregroundColor(.secondary)
                Spacer()
            }

            VStack(spacing: 8) {
                HStack {
                    Text("Name:")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    Spacer()
                    Text(skill.name ?? "Unknown")
                        .font(.subheadline)
                        .fontWeight(.medium)
                }

                HStack {
                    Text("Difficulty:")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    Spacer()
                    Text(skill.difficulty ?? "Unknown")
                        .font(.subheadline)
                        .fontWeight(.medium)
                }

                HStack {
                    Text("Section:")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    Spacer()
                    Text("Section \(skill.sectionOrder)")
                        .font(.subheadline)
                        .fontWeight(.medium)
                }

                if skill.isSequence {
                    HStack {
                        Text("Type:")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        Spacer()
                        Text("Sequence")
                            .font(.subheadline)
                            .fontWeight(.medium)
                    }
                }

                // Explicit Category Selection
                HStack {
                    Text("Category:")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    Spacer()

                    Menu {
                        ForEach(
                            SkillCategoryConstants.mainCategories.filter { $0 != "All" }, id: \.self
                        ) { categoryName in
                            Button(categoryName) {
                                onUpdateCategory(categoryName)
                            }
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Text(skill.category?.name ?? "Uncategorized")
                                .fontWeight(.medium)
                            Image(systemName: "chevron.down")
                                .font(.caption2)
                        }
                        .foregroundColor(.accentColor)
                    }
                    .accessibilityLabel("Category: \(skill.category?.name ?? "Uncategorized")")
                    .accessibilityHint("Double tap to change skill category")
                }
            }
        }
        .padding()
        .background(Color.gray.opacity(0.05))
        .cornerRadius(AppConfiguration.UI.mediumCornerRadius)
    }
}
