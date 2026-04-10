import CheerRulesKit
import SwiftUI

struct SkillCatalogPickerView: View {
    let skills: [OfficialSkill]
    let isLoading: Bool
    let onSelect: (OfficialSkill) -> Void
    let onDismiss: () -> Void

    @State private var searchText = ""

    var body: some View {
        VStack(spacing: 0) {
            header
            searchBar
            content
        }
        .background(RedesignColors.background)
    }

    // MARK: - Subviews

    private var header: some View {
        HStack {
            Text("Add Skill")
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(RedesignColors.textPrimary)

            Spacer()

            Button(action: onDismiss) {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 22))
                    .foregroundColor(RedesignColors.textSecondary)
            }
            .accessibilityLabel("Close")
        }
        .padding(.horizontal, 20)
        .padding(.top, 20)
        .padding(.bottom, 12)
    }

    private var searchBar: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 15))
                .foregroundColor(RedesignColors.textSecondary)

            TextField("Search skills…", text: $searchText)
                .font(.system(size: 15))
                .foregroundColor(RedesignColors.textPrimary)
                .autocorrectionDisabled()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(RedesignColors.cardBackground)
        .cornerRadius(10)
        .padding(.horizontal, 16)
        .padding(.bottom, 12)
    }

    @ViewBuilder
    private var content: some View {
        if isLoading {
            Spacer()
            ProgressView()
                .tint(RedesignColors.stunts)
            Spacer()
        } else if skills.isEmpty {
            Spacer()
            Text("No skills available for this level.")
                .font(.system(size: 14))
                .foregroundColor(RedesignColors.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
            Spacer()
        } else {
            skillList
        }
    }

    private var skillList: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 0) {
                ForEach(groupedSkills, id: \.0) { categoryName, categorySkills in
                    CategorySectionHeader(name: categoryName, count: categorySkills.count)
                    ForEach(categorySkills) { skill in
                        SkillCatalogRow(skill: skill) {
                            onSelect(skill)
                        }
                    }
                }
            }
            .padding(.bottom, 20)
        }
    }

    // MARK: - Data

    var groupedSkills: [(String, [OfficialSkill])] {
        let filtered: [OfficialSkill]
        if searchText.isEmpty {
            filtered = skills
        } else {
            filtered = skills.filter {
                $0.name.localizedCaseInsensitiveContains(searchText)
            }
        }

        let grouped = Dictionary(grouping: filtered) { skill -> String in
            if let sc = skill.scoringCategory {
                return sc.displayName
            }
            return sectionFromCategory(skill.category)
        }

        return grouped.sorted { $0.key < $1.key }
    }

    private func sectionFromCategory(_ category: String) -> String {
        let upper = category.uppercased()
        if upper.contains("STUNT") { return "Stunts" }
        if upper.contains("STANDING") { return "Standing Tumbling" }
        if upper.contains("RUNNING") { return "Running Tumbling" }
        if upper.contains("TOSS") { return "Tosses" }
        if upper.contains("PYRAMID") { return "Pyramid" }
        if upper.contains("JUMP") { return "Jumps" }
        return category
    }
}

// MARK: - Supporting Views

private struct CategorySectionHeader: View {
    let name: String
    let count: Int

    var body: some View {
        HStack {
            Text(name.uppercased())
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(RedesignColors.textSecondary)
                .kerning(0.5)

            Spacer()

            Text("\(count)")
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(RedesignColors.textTertiary)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 8)
        .background(RedesignColors.background)
    }
}

private struct SkillCatalogRow: View {
    let skill: OfficialSkill
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                Text(skill.name)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(RedesignColors.textPrimary)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)

                DifficultyBadge(difficulty: skill.difficulty)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        Divider()
            .background(RedesignColors.navBackground)
            .padding(.leading, 20)
    }
}

