//
//  ScoreboardStore.swift
//  CheerCenter
//

import CheerRulesKit
import Foundation
import SwiftUI

@MainActor
final class ScoreboardStore: ObservableObject {
    @Published var teams: [ScoreboardTeam] = []
    @Published var selectedTeamID: UUID?
    @Published var simulatedAthleteCount: Int?

    private let storageURL: URL

    init(storageURL: URL? = nil) {
        if let storageURL {
            self.storageURL = storageURL
        } else {
            let appSupport = FileManager.default.urls(
                for: .applicationSupportDirectory, in: .userDomainMask
            ).first ?? FileManager.default.temporaryDirectory
            let folder = appSupport.appendingPathComponent("CheerCenterScoreboard", isDirectory: true)
            try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            self.storageURL = folder.appendingPathComponent("scoreboard_teams.json")
        }
        load()
    }

    var selectedTeam: ScoreboardTeam? {
        if let id = selectedTeamID, let match = teams.first(where: { $0.id == id }) {
            return match
        }
        return teams.first
    }

    var evaluation: ScoreboardEvaluation? {
        guard let team = selectedTeam else { return nil }
        return ScoreboardEvaluator.evaluate(team: team, simulatedSize: simulatedAthleteCount)
    }

    var baselineEvaluation: ScoreboardEvaluation? {
        guard let team = selectedTeam else { return nil }
        return ScoreboardEvaluator.evaluate(team: team, simulatedSize: nil)
    }

    var isSimulatingSize: Bool {
        guard let sim = simulatedAthleteCount, let team = selectedTeam else { return false }
        return sim != team.athleteCount
    }

    // MARK: - Team Management

    @discardableResult
    func createTeam(name: String, level: Int, athleteCount: Int) -> ScoreboardTeam {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let team = ScoreboardTeam(
            name: trimmed.isEmpty ? "Level \(level) Team" : trimmed,
            level: min(max(level, 1), 6),
            athleteCount: min(max(athleteCount, 5), 38),
            skills: [],
            jumpBlock: JumpBlockConfiguration(blockType: .triple, jump1: "", jump2: "", jump3: nil)
        )
        teams.append(team)
        selectedTeamID = team.id
        simulatedAthleteCount = nil
        save()
        return team
    }

    func loadSampleTeam() {
        let sample = ScoreboardTeam.sampleLevel4()
        teams.append(sample)
        selectedTeamID = sample.id
        simulatedAthleteCount = nil
        save()
    }

    func selectTeam(_ team: ScoreboardTeam) {
        selectedTeamID = team.id
        simulatedAthleteCount = nil
    }

    func duplicateSelectedTeam() -> ScoreboardTeam? {
        guard var copy = selectedTeam else { return nil }
        copy.id = UUID()
        copy.name = "\(copy.name) Copy"
        copy.createdAt = Date()
        copy.updatedAt = Date()
        teams.append(copy)
        selectedTeamID = copy.id
        simulatedAthleteCount = nil
        save()
        return copy
    }

    func deleteTeam(_ team: ScoreboardTeam) {
        teams.removeAll { $0.id == team.id }
        if selectedTeamID == team.id {
            selectedTeamID = teams.first?.id
            simulatedAthleteCount = nil
        }
        save()
    }

    func updateTeamMeta(name: String, level: Int, athleteCount: Int) {
        mutateSelectedTeam { team in
            let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmed.isEmpty { team.name = trimmed }
            team.level = min(max(level, 1), 6)
            team.athleteCount = min(max(athleteCount, 5), 38)
            if !ScoresheetConstants.isTossAllowed(forLevel: "L\(team.level)") {
                team.skills.removeAll { $0.category == .tosses }
            }
        }
        simulatedAthleteCount = nil
    }

    // MARK: - Skill Mutations

    func addSkill(
        name: String,
        category: ScoreboardCategory,
        tier: SkillTier,
        defaultCount: Int? = nil
    ) {
        guard let team = selectedTeam else { return }
        let thresholds = TeamThresholds.forTeamSize(team.athleteCount)
        let suggestedCount: Int
        if let defaultCount {
            suggestedCount = defaultCount
        } else if category == .tosses {
            suggestedCount = thresholds.tossMajority
        } else {
            suggestedCount = thresholds.most(for: category)
        }

        let entry = RoutineSkillEntry(
            name: name,
            category: category,
            tier: tier,
            count: max(1, suggestedCount),
            isLevelAppropriate: true
        )
        mutateSelectedTeam { $0.skills.append(entry) }
    }

    func updateSkill(_ entry: RoutineSkillEntry) {
        mutateSelectedTeam { team in
            if let index = team.skills.firstIndex(where: { $0.id == entry.id }) {
                team.skills[index] = entry
            }
        }
    }

    func removeSkill(id: UUID) {
        mutateSelectedTeam { team in
            team.skills.removeAll { $0.id == id }
        }
    }

    func updateJumpBlock(_ block: JumpBlockConfiguration) {
        mutateSelectedTeam { team in
            team.jumpBlock = block
        }
    }

    // MARK: - Persistence

    private func mutateSelectedTeam(_ transform: (inout ScoreboardTeam) -> Void) {
        guard let id = selectedTeam?.id,
              let index = teams.firstIndex(where: { $0.id == id })
        else { return }
        transform(&teams[index])
        teams[index].updatedAt = Date()
        save()
    }

    private func load() {
        guard let data = try? Data(contentsOf: storageURL) else { return }
        do {
            let decoded = try JSONDecoder().decode([ScoreboardTeam].self, from: data)
            teams = decoded
            selectedTeamID = decoded.first?.id
        } catch {
            AppLogger.error(
                "Failed to decode scoreboard teams: \(error.localizedDescription)",
                category: .coreData
            )
        }
    }

    private func save() {
        do {
            let data = try JSONEncoder().encode(teams)
            try data.write(to: storageURL, options: [.atomic])
        } catch {
            AppLogger.error(
                "Failed to save scoreboard teams: \(error.localizedDescription)",
                category: .coreData
            )
        }
    }
}
