//
//  SkillViewModel+Official.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import CoreData
import Foundation

extension SkillViewModel {
    func addOfficialSkills(to section: NSManagedObject, level: Int, context: NSManagedObjectContext) {
        Task {
            await withLoading(
                operation: { [weak self] in
                    guard let self else { throw NSError(domain: "SkillViewModel", code: 1, userInfo: [NSLocalizedDescriptionKey: "ViewModel deallocated"]) }
                    let officialSkills = OfficialSkillsData.shared.getSkillsForLevel(level)
                    return try await self.addOfficialSkillsInBackground(officialSkills, toSectionID: section.objectID)
                },
                errorMessage: { _ in "Failed to add official skills" },
                onSuccess: { addedCount in
                    if addedCount == 0 {
                        self.errorMessage = "No new skills added - all Level \(level) skills already exist in this section"
                    } else {
                        self.errorMessage = nil
                    }
                }
            )
        }
    }

    func addAllOfficialSkills(to section: NSManagedObject, context: NSManagedObjectContext) {
        Task {
            await withLoading(
                operation: { [weak self] in
                    guard let self else { throw NSError(domain: "SkillViewModel", code: 1, userInfo: [NSLocalizedDescriptionKey: "ViewModel deallocated"]) }
                    let allOfficialSkills = await OfficialSkillsData.shared.getAllSkills()
                    return try await self.addOfficialSkillsInBackground(allOfficialSkills, toSectionID: section.objectID)
                },
                errorMessage: { _ in "Failed to add all official skills" },
                onSuccess: { addedCount in
                    if addedCount == 0 {
                        self.errorMessage = "No new skills added - all official skills already exist in this section"
                    } else {
                        self.errorMessage = nil
                    }
                }
            )
        }
    }

    func getOfficialSkillsForLevel(_ level: Int) -> [OfficialSkill] { OfficialSkillsData.shared.getSkillsForLevel(level) }
    func getAllOfficialSkills(completion: @escaping ([OfficialSkill]) -> Void) { OfficialSkillsData.shared.getAllSkills(completion: completion) }
    func findOfficialSkill(name: String, difficulty: String, completion: @escaping (OfficialSkill?) -> Void) {
        OfficialSkillsData.shared.findOfficialSkill(name: name, difficulty: difficulty, completion: completion)
    }
    func getSkillLevel(name: String, difficulty: String, completion: @escaping (Int?) -> Void) {
        OfficialSkillsData.shared.getSkillLevel(name: name, difficulty: difficulty, completion: completion)
    }
    func getOfficialSkillsByCategory(_ category: String, completion: @escaping ([OfficialSkill]) -> Void) {
        OfficialSkillsData.shared.getAllSkills { allSkills in
            let filteredSkills = allSkills.filter { $0.category == category }
            completion(filteredSkills)
        }
    }
    func getOfficialSkillsByDifficulty(_ difficulty: String, completion: @escaping ([OfficialSkill]) -> Void) {
        OfficialSkillsData.shared.getAllSkills { allSkills in
            let filteredSkills = allSkills.filter { $0.difficulty == difficulty }
            completion(filteredSkills)
        }
    }

    // MARK: - Background Helper
    fileprivate func addOfficialSkillsInBackground(_ officialSkills: [OfficialSkill], toSectionID sectionID: NSManagedObjectID) async throws -> Int {
        try await coreDataService.performInBackgroundAndSave { backgroundContext in
            let sectionInContext = backgroundContext.object(with: sectionID)
            guard let skillEntity = NSEntityDescription.entity(forEntityName: "Skill", in: backgroundContext) else {
                throw NSError(domain: "SkillCreation", code: 1, userInfo: [NSLocalizedDescriptionKey: "Failed to create Skill entity"])
            }
            let skills = sectionInContext.mutableSetValue(forKey: "skills")
            var addedCount = 0
            let existingSkills = skills.allObjects.compactMap { $0 as? Skill }
            for officialSkill in officialSkills {
                let exists = existingSkills.contains { skill in
                    skill.name == officialSkill.name && skill.difficulty == officialSkill.difficulty
                }
                if !exists {
                    let skill = Skill(entity: skillEntity, insertInto: backgroundContext)
                    skill.id = UUID()
                    skill.name = officialSkill.name
                    skill.difficulty = officialSkill.difficulty
                    skill.isSequence = officialSkill.isSequence
                    skill.sequenceSkills = officialSkill.sequenceSkills
                    skill.section = sectionInContext as? Section
                    skills.add(skill)
                    addedCount += 1
                }
            }
            return addedCount
        }
    }
}
