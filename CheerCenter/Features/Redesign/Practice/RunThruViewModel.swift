import CheerRulesKit
import Foundation

// MARK: - Supporting Types

struct RunThruSection: Identifiable {
    let id = UUID()
    let name: String
    let sectionOrder: Int16
    let targets: [MistakeTarget]
    var mistakes: [LoggedMistake] = []

    var isClean: Bool { mistakes.isEmpty }

    func mistake(for target: MistakeTarget) -> LoggedMistake? {
        mistakes.last { $0.target == target }
    }
}

struct MistakeTarget: Identifiable, Hashable {
    let id: String
    let name: String
    let isGroup: Bool
}

struct LoggedMistake: Identifiable {
    let id = UUID()
    let target: MistakeTarget
    let type: PerformanceStatus
}

// MARK: - ViewModel

@MainActor
class RunThruViewModel: ObservableObject {
    @Published var sections: [RunThruSection] = []
    @Published var isLive = false
    @Published var selectedMistakeTarget: MistakeTarget?
    @Published var showMistakeSheet = false

    let team: Team
    private let runThruService: RunThruService
    private var activeRunThru: RunThru?
    private var selectedSectionIndex: Int?

    // Group-based category names (lower-cased for comparison)
    private static let groupCategories: Set<String> = ["stunt", "stunts", "pyramid", "pyramids", "toss", "tosses"]

    init(team: Team, runThruService: RunThruService) {
        self.team = team
        self.runThruService = runThruService
        buildSections()
    }

    // MARK: - Section Building

    private func buildSections() {
        guard let routine = team.routine,
              let skillsSet = routine.skills as? Set<Skill> else {
            sections = []
            return
        }

        // Group skills by sectionName
        let grouped = Dictionary(grouping: skillsSet) { $0.sectionName ?? "Other" }

        var result: [RunThruSection] = []

        for (sectionName, skills) in grouped {
            // Determine sectionOrder from any skill in the group
            let sectionOrder = skills.first?.sectionOrder ?? 0

            // Decide if group-based by checking category names
            let isGroupBased = skills.contains { skill in
                let catName = (skill.category?.name ?? "").lowercased()
                return Self.groupCategories.contains(catName)
            }

            let targets: [MistakeTarget]
            if isGroupBased {
                // Extract unique stunt groups across all skills in this section
                // ⚡ Bolt: Use .lazy.compactMap().joined() to avoid intermediate array allocations
                let groups = Array(skills.lazy.compactMap { $0.stuntGroups?.allObjects as? [StuntGroup] }.joined())
                let unique = Dictionary(grouping: groups) { $0.name ?? "Group" }
                    .keys
                    .sorted()
                targets = unique.map { name in
                    MistakeTarget(id: "\(sectionName)_group_\(name)", name: name, isGroup: true)
                }
            } else {
                // Extract unique athletes across all skills in this section
                // ⚡ Bolt: Use .lazy.compactMap().joined() to avoid intermediate array allocations
                let athletes = Array(skills.lazy.compactMap { $0.athletes?.allObjects as? [Athlete] }.joined())
                let unique = Dictionary(grouping: athletes) { $0.displayName }
                    .keys
                    .sorted()
                targets = unique.map { name in
                    MistakeTarget(id: "\(sectionName)_athlete_\(name)", name: name, isGroup: false)
                }
            }

            // If no targets resolved, skip empty section
            if targets.isEmpty { continue }

            result.append(RunThruSection(
                name: sectionName,
                sectionOrder: sectionOrder,
                targets: targets
            ))
        }

        // Sort by sectionOrder, then name for stability
        sections = result.sorted {
            if $0.sectionOrder != $1.sectionOrder {
                return $0.sectionOrder < $1.sectionOrder
            }
            return $0.name < $1.name
        }
    }

    // MARK: - Run-Thru Lifecycle

    func startRunThru() async {
        do {
            let runThru = try await runThruService.createRunThru(for: team)
            activeRunThru = runThru
            isLive = true
        } catch {
            AppLogger.error("RunThruViewModel: failed to start run-thru: \(error)", category: .business)
        }
    }

    func endRunThru() {
        isLive = false
        activeRunThru = nil
    }

    // MARK: - Mistake Tracking

    func tapTarget(_ target: MistakeTarget, inSection sectionIndex: Int) {
        selectedMistakeTarget = target
        selectedSectionIndex = sectionIndex
        showMistakeSheet = true
    }

    func logMistake(type: PerformanceStatus) {
        guard let target = selectedMistakeTarget,
              let sectionIndex = selectedSectionIndex,
              sections.indices.contains(sectionIndex) else {
            showMistakeSheet = false
            return
        }

        let mistake = LoggedMistake(target: target, type: type)

        // Remove any existing mistake for this target, then add the new one
        sections[sectionIndex].mistakes.removeAll { $0.target == target }
        sections[sectionIndex].mistakes.append(mistake)

        // Persist to Core Data asynchronously
        let sectionName = sections[sectionIndex].name
        Task {
            await persistMistake(mistake, sectionName: sectionName)
        }

        showMistakeSheet = false
        selectedMistakeTarget = nil
        selectedSectionIndex = nil
    }

    func cancelMistakeSheet() {
        showMistakeSheet = false
        selectedMistakeTarget = nil
        selectedSectionIndex = nil
    }

    // MARK: - Private

    private func persistMistake(_ mistake: LoggedMistake, sectionName: String) async {
        guard let runThru = activeRunThru else { return }
        do {
            try await runThruService.addMistake(
                to: runThru,
                type: mistake.type,
                sectionName: sectionName,
                skillName: mistake.target.name,
                groupName: mistake.target.isGroup ? mistake.target.name : nil,
                athleteName: mistake.target.isGroup ? nil : mistake.target.name
            )
        } catch {
            AppLogger.error("RunThruViewModel: failed to persist mistake: \(error)", category: .business)
        }
    }
}
