import CoreData
import Foundation
import SwiftUI

enum TeamTab: String, CaseIterable {
    case overview = "Overview"
    case athletes = "Athletes"
    case routine = "Routine"
    case practice = "Practice"
    case stunts = "Stunts"
}

@MainActor
final class TeamWorkspaceViewModel: BaseViewModel {
    @Published var selectedTab: TeamTab = .overview
    @Published private(set) var teamViewModel: TeamViewModel
    @Published private(set) var athleteViewModel: AthleteViewModel
    @Published private(set) var stuntGroupViewModel: StuntGroupViewModel
    
    func loadDataForTeam(_ team: Team) {
        Task { [weak self] in
            await self?.teamViewModel.loadDataForTeam(team)