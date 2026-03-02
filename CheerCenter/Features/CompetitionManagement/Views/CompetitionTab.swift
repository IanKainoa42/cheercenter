import CoreData
import SwiftUI

// Shared formatter to avoid expensive instantiation in loops
private let ordinalFormatter: NumberFormatter = {
    let formatter = NumberFormatter()
    formatter.numberStyle = .ordinal
    return formatter
}()

enum CompetitionError: LocalizedError {
    case deleteFailed(Error)

    var errorDescription: String? {
        switch self {
        case .deleteFailed(let underlyingError):
            return "Failed to delete competition: \(underlyingError.localizedDescription)"
        }
    }
}

struct CompetitionTab: View {
    let team: Team
    @EnvironmentObject private var competitionViewModel: CompetitionViewModel

    // FetchRequest for competitions
    @FetchRequest
    private var competitions: FetchedResults<Competition>

    init(team: Team) {
        self.team = team
        guard !TestConfig.isRunningTests else {
            self._competitions = FetchRequest(
                sortDescriptors: [],
                predicate: NSPredicate(value: false)
            )
            return
        }
        self._competitions = FetchRequest(
            sortDescriptors: [NSSortDescriptor(keyPath: \Competition.date, ascending: false)],
            predicate: NSPredicate(format: "team == %@", team),
            animation: .default
        )
    }

    private struct CompetitionGroup: Identifiable {
        let id = UUID()
        let year: Int
        let competitions: [Competition]
    }

    private var groupedCompetitions: [CompetitionGroup] {
        // Optimized: Filtering is now done via FetchRequest predicate (DB level) instead of in-memory.
        // Also avoids O(N) filtering on every view update.
        let grouped = Dictionary(grouping: competitions) { competition in
            Calendar.current.component(.year, from: competition.date ?? Date())
        }
        return grouped.map { CompetitionGroup(year: $0.key, competitions: $0.value) }
            .sorted { $0.year > $1.year }
    }

    var body: some View {
        ZStack {
            if groupedCompetitions.isEmpty {
                EmptyStateView(
                    systemImage: "trophy",
                    title: "No Competitions Yet",
                    message:
                        "Add your first competition to start tracking your team's performance.",
                    actionTitle: "Add Competition"
                ) { competitionViewModel.prepareForNewCompetition() }
            } else {
                competitionList
                    .listStyle(.insetGrouped)
            }
        }
        .preference(key: CompetitionDataPresenceKey.self, value: !competitions.isEmpty)
        .toolbar {
            competitionToolbar
        }
        .sheet(isPresented: $competitionViewModel.showingAddCompetition) {
            AddCompetitionView()
                .environmentObject(competitionViewModel)
        }
        .modifier(CompetitionAlerts())
        .sheet(item: $competitionViewModel.selectedCompetition) { competition in
            // Only show detail sheet if we are NOT showing the add/edit sheet
            if !competitionViewModel.showingAddCompetition {
                CompetitionDetailView(competition: competition)
                    .environmentObject(competitionViewModel)
            }
        }
    }

    // MARK: - List Content

    private var competitionList: some View {
        List {
            overviewSection

            ForEach(groupedCompetitions) { group in
                SwiftUI.Section(header: Text(String(group.year))) {
                    ForEach(group.competitions) { competition in
                        NavigationLink(value: competition) {
                            CompetitionRowView(competition: competition)
                        }
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            Button(role: .destructive) {
                                competitionViewModel.competitionPendingDeletion =
                                    competition
                                competitionViewModel.showingDeleteAlert = true
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }

                            Button {
                                competitionViewModel.prepareForEdit(competition)
                            } label: {
                                Label("Edit", systemImage: "pencil")
                            }
                            .tint(AppConfiguration.Colors.primary)
                        }
                    }
                }
            }
        }
    }

    private var overviewSection: some View {
        SwiftUI.Section {
            VStack(spacing: AppConfiguration.UI.mediumPadding) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Total Competitions")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text("\(allCompetitions.count)")
                            .font(.title2)
                            .fontWeight(.bold)
                    }

                    Spacer()

                    VStack(alignment: .trailing, spacing: 4) {
                        Text("Best Placement")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        if let bestPlacement = bestPlacement {
                            Text(formatPlacement(bestPlacement))
                                .font(.title2)
                                .fontWeight(.bold)
                                .foregroundColor(AppConfiguration.Colors.gold)
                        } else {
                            Text("—")
                                .font(.title2)
                                .foregroundColor(.secondary)
                        }
                    }
                }

                // Seasonal Insights
                SeasonalInsightsView(competitions: allCompetitions)
            }
            .padding(.vertical, AppConfiguration.UI.smallPadding)
        } header: {
            Text("Overview")
        }
    }

    private var allCompetitions: [Competition] {
        groupedCompetitions.flatMap { $0.competitions }
    }

    private var bestPlacement: Int16? {
        groupedCompetitions
            .flatMap { $0.competitions }
            .compactMap { $0.placement > 0 ? $0.placement : nil }
            .min()
    }

    private func formatPlacement(_ placement: Int16) -> String {
        let suffix: String
        switch placement {
        case 1: suffix = "st"
        case 2: suffix = "nd"
        case 3: suffix = "rd"
        default: suffix = "th"
        }
        return "\(placement)\(suffix)"
    }

    // MARK: - Toolbar

    @ToolbarContentBuilder
    private var competitionToolbar: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            Button {
                competitionViewModel.prepareForNewCompetition()
            } label: {
                Label("Add Competition", systemImage: "plus")
            }
        }
    }
    @ViewBuilder
    private var competitionDetailSheet: some View {
        if let competition = competitionViewModel.selectedCompetition {
            CompetitionDetailView(competition: competition)
                .environmentObject(competitionViewModel)
        } else {
            EmptyView()
        }
    }
}

// MARK: - Competition Row View

struct CompetitionRowView: View {
    let competition: Competition

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: competition.eventTypeEnum.icon)
                .font(.title2)
                .foregroundColor(.accentColor)
                .frame(width: 40)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 4) {
                Text(competition.name ?? "Unnamed Competition")
                    .font(.headline)

                HStack(spacing: 8) {
                    Text(competition.formattedDate)
                        .font(.caption)
                        .foregroundColor(.secondary)

                    if let location = competition.location, !location.isEmpty {
                        Text("•")
                            .foregroundColor(.secondary)
                        Text(location)
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .lineLimit(1)
                    }
                }
            }

            Spacer()

            if competition.placement > 0 {
                PlacementBadge(placement: competition.placement)
            }
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityLabelText)
        .accessibilityHint("Double tap to view competition details")
    }

    private var accessibilityLabelText: String {
        var label = competition.name ?? "Unnamed Competition"
        label += ", \(competition.formattedDate)"
        if let location = competition.location, !location.isEmpty {
            label += ", at \(location)"
        }
        if competition.placement > 0 {
            label += ", placed \(formattedPlacement(competition.placement))"
        }
        return label
    }

    private func formattedPlacement(_ placement: Int16) -> String {
        ordinalFormatter.string(from: NSNumber(value: placement)) ?? "\(placement)"
    }
}

// MARK: - Placement Badge

struct PlacementBadge: View {
    let placement: Int16

    var body: some View {
        Text(formattedPlacement)
            .font(.caption)
            .fontWeight(.bold)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(badgeColor)
            .foregroundColor(placement == 1 ? .primary : .white)
            .cornerRadius(AppConfiguration.UI.smallCornerRadius)
    }

    private var formattedPlacement: String {
        ordinalFormatter.string(from: NSNumber(value: placement)) ?? "\(placement)"
    }

    private var badgeColor: Color {
        switch placement {
        case 1: return AppConfiguration.Colors.gold
        case 2: return .gray
        case 3: return .orange
        default: return AppConfiguration.Colors.primary
        }
    }
}

// MARK: - Preference Key

struct CompetitionDataPresenceKey: PreferenceKey {
    static var defaultValue: Bool = true

    static func reduce(value: inout Bool, nextValue: () -> Bool) {
        value = nextValue()
    }
}

// MARK: - Competition Alerts

struct CompetitionAlerts: ViewModifier {
    @EnvironmentObject private var competitionViewModel: CompetitionViewModel

    func body(content: Content) -> some View {
        content
            .alert(
                "An Error Occurred",
                isPresented: .init(
                    get: { competitionViewModel.viewState.error != nil },
                    set: { _ in competitionViewModel.viewState.clearError() }),
                actions: {
                    Button("OK") { competitionViewModel.viewState.clearError() }
                },
                message: {
                    Text(
                        competitionViewModel.viewState.error?.localizedDescription
                            ?? "Sorry, something went wrong.")
                }
            )
            .alert(
                "Delete this competition?",
                isPresented: $competitionViewModel.showingDeleteAlert
            ) {
                Button("Delete", role: .destructive) {
                    Task { await handleConfirmDelete() }
                }
                Button("Cancel", role: .cancel) {
                    competitionViewModel.competitionPendingDeletion = nil
                }
            }
    }

    private func handleConfirmDelete() async {
        if let pending = competitionViewModel.competitionPendingDeletion {
            do {
                try await competitionViewModel.deleteCompetition(pending)
            } catch {
                competitionViewModel.viewState.setError(CompetitionError.deleteFailed(error))
            }
            await MainActor.run {
                competitionViewModel.competitionPendingDeletion = nil
            }
        }
    }
}

// MARK: - Preview

#Preview {
    let context = PersistenceController.preview.container.viewContext
    let team = Team(context: context)
    team.id = UUID()
    team.name = "Preview Team"

    return CompetitionTab(team: team)
        .environmentObject(
            CompetitionViewModel(
                coreDataService: BaseCoreDataService(
                    context: context)))
}
