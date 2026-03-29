import Foundation

@MainActor
class TeamRosterViewModel: ObservableObject {
    @Published var athletes: [Athlete] = []
    @Published var stuntGroups: [StuntGroup] = []
    @Published var isLoading = false

    private let athleteService: AthleteCRUDService
    let team: Team

    init(team: Team, athleteService: AthleteCRUDService) {
        self.team = team
        self.athleteService = athleteService
        loadData()
    }

    func loadData() {
        athletes = (team.athletes?.allObjects as? [Athlete])?
            .sorted { $0.displayName < $1.displayName } ?? []
        stuntGroups = (team.stuntGroups?.allObjects as? [StuntGroup])?
            .sorted { ($0.name ?? "") < ($1.name ?? "") } ?? []
    }

    func addAthlete(name: String) async {
        do {
            _ = try await athleteService.addAthlete(name: name, to: team)
            loadData()
        } catch {
            AppLogger.error("Failed to add athlete: \(error)", category: .business)
        }
    }

    func deleteAthlete(_ athlete: Athlete) async {
        do {
            try await athleteService.deleteAthlete(athlete)
            loadData()
        } catch {
            AppLogger.error("Failed to delete athlete: \(error)", category: .business)
        }
    }
}
