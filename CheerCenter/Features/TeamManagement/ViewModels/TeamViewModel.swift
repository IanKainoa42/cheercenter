import CoreData
import Foundation
import SwiftUI

enum TeamError: LocalizedError {
    case loadFailed(Error)
    case updateFailed(Error)

    var errorDescription: String? {
        switch self {
        case .loadFailed(let underlyingError):
            return "Failed to load team data: \(underlyingError.localizedDescription)"
        case .updateFailed(let underlyingError):
            return "Failed to update team: \(underlyingError.localizedDescription)"
        }
    }
}

@MainActor
public final class TeamViewModel: ObservableObject, BaseViewModel {
    @Published public var viewState = ViewState()

    // MARK: - Published Properties
    @Published var team: Team?
    @Published var athletes: [Athlete] = []
    @Published var stuntGroups: [StuntGroup] = []
    @Published var routine: Routine?

    // MARK: - Dependencies

    private let coreDataService: BaseCoreDataService

    // MARK: - Initialization

    init(team: Team, coreDataService: BaseCoreDataService? = nil) {
        self.coreDataService = coreDataService ?? BaseCoreDataService()
        self.team = team
        loadTeamData()
    }

    // MARK: - Data Loading

    private func loadTeamData() {
        guard let team = team else { return }

        Task { [weak self] in
            await self?.withLoading(
                operationName: "load team data",
                operation: {
                    let coreDataService = self?.coreDataService
                    async let athletesResult = try coreDataService?.fetchForTeamInBackground(
                        entityName: "Athlete", team: team,
                        sortDescriptors: [NSSortDescriptor(key: "name", ascending: true)])
                    async let stuntGroupsResult = try coreDataService?.fetchForTeamInBackground(
                        entityName: "StuntGroup", team: team,
                        sortDescriptors: [NSSortDescriptor(key: "name", ascending: true)])

                    let athletes = (try await athletesResult)?.compactMap { $0 as? Athlete } ?? []
                    let stuntGroups =
                        (try await stuntGroupsResult)?.compactMap { $0 as? StuntGroup } ?? []

                    return (athletes, stuntGroups)
                },
                onSuccess: { athletes, stuntGroups in
                    self?.athletes = athletes
                    self?.stuntGroups = stuntGroups
                    self?.routine = team.routine
                },
                onError: { error in
                    self?.viewState.setError(TeamError.loadFailed(error))
                }
            )
        }
    }

    // MARK: - Team Management

    func updateTeam(name: String, level: Int16, division: String?) async {
        guard let team = team else { return }

        await withLoading(
            operationName: "update team",
            operation: {
                try await self.coreDataService.performInBackgroundAndSave { context in
                    guard let teamInContext = context.object(with: team.objectID) as? Team else {
                        throw TeamError.updateFailed(
                            NSError(
                                domain: "TeamViewModel", code: 1,
                                userInfo: [NSLocalizedDescriptionKey: "Team not found in context"]))
                    }

                    teamInContext.name = name
                    teamInContext.level = level
                    teamInContext.division = division

                    return teamInContext
                }
            },
            onSuccess: { updatedTeam in
                self.team = updatedTeam
            })
    }

    func addAthlete(name: String) async {
        guard let team = team else { return }
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let forbiddenNames = ["athlete", "new athlete"]

        guard !trimmedName.isEmpty else {
            AppLogger.error(
                "TeamViewModel: Attempted to add athlete with empty name",
                category: .business)
            return
        }

        guard !forbiddenNames.contains(trimmedName.lowercased()) else {
            AppLogger.error(
                "TeamViewModel: Attempted to add athlete with forbidden name",
                category: .business)
            return
        }

        await withLoading(
            operation: {
                try await self.coreDataService.performInBackgroundAndSave { context in
                    guard let teamInContext = context.object(with: team.objectID) as? Team else {
                        throw NSError(
                            domain: "TeamViewModel", code: 1,
                            userInfo: [NSLocalizedDescriptionKey: "Team not found in context"])
                    }

                    let athlete = Athlete(context: context)
                    athlete.id = UUID()
                    athlete.name = trimmedName
                    athlete.team = teamInContext

                    return athlete
                }
            },
            onSuccess: { newAthlete in
                self.athletes.append(newAthlete)
            })
    }

    func deleteAthlete(_ athlete: Athlete) async {
        await withLoading(
            operation: {
                try await self.coreDataService.performInBackgroundAndSave { context in
                    guard let athleteInContext = context.object(with: athlete.objectID) as? Athlete
                    else {
                        return ()
                    }
                    context.delete(athleteInContext)
                    return ()
                }
            },
            onSuccess: { _ in
                self.athletes.removeAll { $0.objectID == athlete.objectID }
            })
    }

    // MARK: - Computed Properties

    var athleteCount: Int {
        athletes.count
    }

    var stuntGroupCount: Int {
        stuntGroups.count
    }

    var hasRoutine: Bool {
        routine != nil
    }
}
