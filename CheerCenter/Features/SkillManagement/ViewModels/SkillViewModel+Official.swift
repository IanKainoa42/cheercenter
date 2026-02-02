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
        Task { [weak self] in
            guard let self else { return }
            viewState.setLoading(true)

            do {
                let officialSkills = await OfficialSkillsData.shared.getSkillsForLevel(level)
                let addedCount = try await addOfficialSkillsInBackground(
                    officialSkills, toSectionID: section.objectID)

                await MainActor.run { [weak self] in
                    guard let self else { return }
                    self.viewState.setLoading(false)
                    if addedCount == 0 {
                        self.viewState.setError(
                            SkillError.validationFailed(
                                "No new skills added - all Level \(level) skills already exist in this section"
                            )
                        )
                    } else {
                        self.viewState.clearError()
                    }
                }
            } catch {
                await MainActor.run {
                    AppLogger.error(
                        "SkillViewModel: Failed to add official skills - \(error.localizedDescription)",
                        category: .coreData)
                }
            }
        }
    }

    func addAllOfficialSkills(to section: NSManagedObject, context: NSManagedObjectContext) {
        Task { [weak self] in
            guard let self else { return }
            viewState.setLoading(true)

            do {
                let allOfficialSkills = try await OfficialSkillsData.shared.getAllSkills()
                let addedCount = try await addOfficialSkillsInBackground(
                    allOfficialSkills, toSectionID: section.objectID)

                await MainActor.run { [weak self] in
                    guard let self else { return }
                    self.viewState.setLoading(false)
                    if addedCount == 0 {
                        self.viewState.setError(
                            SkillError.validationFailed(
                                "No new skills added - all official skills already exist in this section"
                            )
                        )
                    } else {
                        self.viewState.clearError()
                    }
                }
            } catch {
                await MainActor.run { [weak self] in
                    guard let self else { return }
                    self.viewState.setError(
                        SkillError.creationFailed(
                            "Failed to add all official skills: \(error.localizedDescription)"
                        )
                    )
                }
            }
        }
    }

    func getOfficialSkillsForLevel(_ level: Int) async -> [OfficialSkill] {
        await OfficialSkillsData.shared.getSkillsForLevel(level)
    }

    func getAllOfficialSkills(completion: @escaping ([OfficialSkill]) -> Void) {
        Task { [weak self] in
            do {
                let skills = try await OfficialSkillsData.shared.getAllSkills()
                await MainActor.run {
                    completion(skills)
                }
            } catch {
                await MainActor.run { [weak self] in
                    _ = self // silence unused warning
                    AppLogger.error(
                        "SkillViewModel: Error loading all official skills - \(error.localizedDescription)",
                        category: .coreData)
                    completion([])
                }
            }
        }
    }

    func findOfficialSkill(
        name: String, difficulty: String, completion: @escaping (OfficialSkill?) -> Void
    ) {
        Task { [weak self] in
            _ = self // silence unused warning
            let skill = await OfficialSkillsData.shared.findOfficialSkill(
                name: name, difficulty: difficulty)
            await MainActor.run {
                completion(skill)
            }
        }
    }

    func getSkillLevel(name: String, difficulty: String, completion: @escaping (Int?) -> Void) {
        Task { [weak self] in
            _ = self // silence unused warning
            let skill = await OfficialSkillsData.shared.findOfficialSkill(
                name: name, difficulty: difficulty)
            await MainActor.run {
                completion(skill?.level)
            }
        }
    }

    func getOfficialSkillsByCategory(
        _ category: String, completion: @escaping ([OfficialSkill]) -> Void
    ) {
        Task { [weak self] in
            _ = self // silence unused warning
            do {
                let allSkills = try await OfficialSkillsData.shared.getAllSkills()
                let filteredSkills = allSkills.filter { $0.category == category }
                await MainActor.run {
                    completion(filteredSkills)
                }
            } catch {
                await MainActor.run {
                    AppLogger.error(
                        "SkillViewModel: Error loading skills by category: \(error.localizedDescription)",
                        category: .coreData)
                    completion([])
                }
            }
        }
    }

    func getOfficialSkillsByDifficulty(
        _ difficulty: String, completion: @escaping ([OfficialSkill]) -> Void
    ) {
        Task { [weak self] in
            _ = self // silence unused warning
            do {
                let allSkills = try await OfficialSkillsData.shared.getAllSkills()
                let filteredSkills = allSkills.filter { $0.difficulty == difficulty }
                await MainActor.run {
                    completion(filteredSkills)
                }
            } catch {
                await MainActor.run {
                    AppLogger.error(
                        "SkillViewModel: Error loading skills by difficulty: \(error.localizedDescription)",
                        category: .coreData)
                    completion([])
                }
            }
        }
    }

    // MARK: - Background Helper
    fileprivate func addOfficialSkillsInBackground(
        _ officialSkills: [OfficialSkill],
        // swiftlint:disable:next nsmanagedobjectid
        toSectionID sectionID: NSManagedObjectID
    ) async throws -> Int {
        guard !officialSkills.isEmpty else { return 0 }

        let parentContext = PersistenceController.shared.container.viewContext

        return try await withCheckedThrowingContinuation { continuation in
            let backgroundContext = NSManagedObjectContext(
                concurrencyType: .privateQueueConcurrencyType)
            backgroundContext.parent = parentContext
            backgroundContext.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy

            backgroundContext.perform {
                do {
                    let sectionInContext = backgroundContext.object(with: sectionID)
                    guard
                        let skillEntity = NSEntityDescription.entity(
                            forEntityName: "Skill", in: backgroundContext)
                    else {
                        throw NSError(
                            domain: "SkillCreation", code: 1,
                            userInfo: [NSLocalizedDescriptionKey: "Failed to create Skill entity"])
                    }

                    let skills = sectionInContext.mutableSetValue(forKey: "skills")
                    var addedCount = 0

                    var existingKeys = Set<String>(
                        minimumCapacity: skills.count + officialSkills.count)
                    for case let existing as NSManagedObject in skills {
                        guard let rawName = existing.value(forKey: "name") as? String else {
                            continue
                        }
                        let normalizedName = rawName.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !normalizedName.isEmpty else { continue }
                        let rawDifficulty = (existing.value(forKey: "difficulty") as? String) ?? ""
                        let normalizedDifficulty = rawDifficulty.trimmingCharacters(
                            in: .whitespacesAndNewlines)
                        existingKeys.insert(
                            "\(normalizedName.lowercased())|\(normalizedDifficulty.lowercased())")
                    }

                    for officialSkill in officialSkills {
                        let normalizedName = officialSkill.name.trimmingCharacters(
                            in: .whitespacesAndNewlines)
                        guard !normalizedName.isEmpty else { continue }

                        let normalizedDifficulty = officialSkill.difficulty.trimmingCharacters(
                            in: .whitespacesAndNewlines)
                        let key =
                            "\(normalizedName.lowercased())|\(normalizedDifficulty.lowercased())"
                        guard !existingKeys.contains(key) else { continue }
                        existingKeys.insert(key)

                        let skill = NSManagedObject(
                            entity: skillEntity, insertInto: backgroundContext)
                        skill.setValue(UUID(), forKey: "id")
                        skill.setValue(normalizedName, forKey: "name")
                        skill.setValue(normalizedDifficulty, forKey: "difficulty")
                        skill.setValue(officialSkill.isSequence, forKey: "isSequence")
                        skill.setValue(officialSkill.sequenceSkills, forKey: "sequenceSkills")
                        skill.setValue(sectionInContext, forKey: "section")
                        skills.add(skill)
                        addedCount += 1
                    }

                    if backgroundContext.hasChanges {
                        try backgroundContext.save()

                        var parentSaveError: Error?
                        parentContext.performAndWait {
                            guard parentContext.hasChanges else { return }
                            do {
                                try parentContext.save()
                            } catch {
                                parentSaveError = error
                            }
                        }
                        if let parentSaveError = parentSaveError { throw parentSaveError }
                    }

                    continuation.resume(returning: addedCount)
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }
}
