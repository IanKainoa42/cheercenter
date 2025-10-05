//
//  StuntGroupViewModel+Accessors.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import CoreData
import Foundation

extension StuntGroupViewModel {
    func getStuntGroupName(_ stuntGroup: StuntGroup) -> String { stuntGroup.name ?? "Unknown Stunt Group" }
    func getStuntGroupTeam(_ stuntGroup: StuntGroup) -> Team? { stuntGroup.team }
    func getStuntGroupFlyer(_ stuntGroup: StuntGroup) -> Athlete? { stuntGroup.flyer }
    func getStuntGroupSpotter(_ stuntGroup: StuntGroup) -> Athlete? { stuntGroup.spotter }
    func getStuntGroupMainBase(_ stuntGroup: StuntGroup) -> Athlete? { stuntGroup.mainBase }
    func getStuntGroupSideBase(_ stuntGroup: StuntGroup) -> Athlete? { stuntGroup.sideBase }
    func getStuntGroupFrontSpot(_ stuntGroup: StuntGroup) -> Athlete? { stuntGroup.frontSpot }

    /// Get skills for a stunt group by category
    func getSkillsForCategory(_ category: NSManagedObject, for stuntGroup: StuntGroup) -> [Skill] {
        guard let skills = stuntGroup.skills?.allObjects as? [Skill] else { return [] }
        return skills.filter { skill in skill.category?.objectID == category.objectID }
    }

    /// Get all categories that a stunt group has skills in
    func getCategoriesForStuntGroup(_ stuntGroup: StuntGroup) -> [NSManagedObject] {
        guard let skills = stuntGroup.skills?.allObjects as? [Skill] else { return [] }
        let categories = skills.compactMap { $0.category }
        let uniqueIDs = Set(categories.map { $0.objectID })
        return uniqueIDs.compactMap { id in categories.first { $0.objectID == id } }
    }

    /// Get skill count by category for a stunt group
    func getSkillCountByCategory(for stuntGroup: StuntGroup) -> [String: Int] {
        guard let skills = stuntGroup.skills?.allObjects as? [Skill] else { return [:] }
        var counts: [String: Int] = [:]
        for skill in skills {
            if let category = skill.category, let name = category.value(forKey: "name") as? String {
                counts[name, default: 0] += 1
            }
        }
        return counts
    }

    /// Get all available categories
    func getAllCategories() -> [NSManagedObject] { CategoryService.shared.getAllCategories() }
}
