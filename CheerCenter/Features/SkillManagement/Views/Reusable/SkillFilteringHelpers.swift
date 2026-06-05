//
//  SkillFilteringHelpers.swift
//  CheerCenter
//
//  Created by Ian Richardson on 1/30/25.
//

import CoreData
import Foundation

/// Shared helper functions for filtering and categorizing skills across skill management views
/// Consolidates duplicate logic from AddSkillView, BulkAddSkillsView, and SkillReplacementView
struct SkillFilteringHelpers {
    /// Maps section name to default category name (String)
    /// Used for initial category selection based on section name
    static func getDefaultCategoryName(for sectionName: String) -> String {


        if sectionName.localizedCaseInsensitiveContains("running tumbling") {
            return "Running Tumbling"
        } else if sectionName.localizedCaseInsensitiveContains("standing tumbling") {
            return "Standing Tumbling"
        } else if sectionName.localizedCaseInsensitiveContains("stunt") {
            return "Stunt"
        } else if sectionName.localizedCaseInsensitiveContains("toss") {
            return "Toss"
        } else if sectionName.localizedCaseInsensitiveContains("jump") {
            return "Jump"
        } else if sectionName.localizedCaseInsensitiveContains("pyramid") {
            return "Pyramid"
        }

        return "All"
    }

    /// Maps section name to NSManagedObject category (for Core Data)
    /// Used when category picker requires NSManagedObject instances
    static func getDefaultCategoryObject(
        for sectionName: String,
        from availableCategories: [SkillCategory]
    ) -> SkillCategory? {
        let categoryName = getDefaultCategoryName(for: sectionName)
        return availableCategories.first {
            ($0.value(forKey: "name") as? String) == categoryName
        }
    }

    /// Filters skills by selected category tab
    /// Used for tab-based category filtering in AddSkillView and BulkAddSkillsView
    static func filterSkillsForTab(
        _ skills: [OfficialSkill],
        categoryName: String
    ) -> [OfficialSkill] {
        if categoryName == "All" {
            return skills
        }

        return skills.filter { skill in
            switch categoryName {
            case "Stunts":
                return skill.category.hasPrefix("Stunts")
            case "Tosses":
                return skill.category == "Tosses"
            case "Standing Tumbling":
                return skill.category == "Standing Tumbling"
            case "Running Tumbling":
                return skill.category == "Running Tumbling"
            case "Jumps":
                return skill.category == "Jumps"
            case "Pyramid":
                return skill.category == "Pyramid"
            default:
                return true
            }
        }
    }

    /// Filters skills by category object and search text
    /// Handles stunt-only filtering, category filtering, and search text filtering
    static func filterSkills(
        _ skills: [OfficialSkill],
        category: SkillCategory?,
        searchText: String,
        filterToStuntSkillsOnly: Bool = false
    ) -> [OfficialSkill] {
        var filtered = skills

        // Apply stunt-only filter if needed
        if filterToStuntSkillsOnly {
            filtered = filtered.filter { skill in
                skill.category.hasPrefix("Stunts") || skill.category == "Stunts"
            }
        }

        // Apply category filter
        if let selectedCategory = category,
            let categoryName = selectedCategory.value(forKey: "name") as? String {
            filtered = filtered.filter { skill in
                switch categoryName {
                case "Stunt":
                    return skill.category.hasPrefix("Stunts")
                case "Toss":
                    return skill.category == "Tosses"
                case "Standing Tumbling":
                    return skill.category == "Standing Tumbling"
                case "Running Tumbling":
                    return skill.category == "Running Tumbling"
                case "Jump":
                    // Jump skills aren't in official skills data, so return empty
                    return false
                case "Pyramid":
                    return skill.category == "Pyramid"
                default:
                    return skill.category == categoryName
                }
            }
        }

        // Apply search filter
        if !searchText.isEmpty {
            filtered = filtered.filter {
                $0.name.localizedCaseInsensitiveContains(searchText)
            }
        }

        return filtered
    }
}
