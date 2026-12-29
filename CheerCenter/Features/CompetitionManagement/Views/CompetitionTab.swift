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

    // SectionedFetchRequest for competitions (Optimization: Grouping in CoreData)
    @SectionedFetchRequest(
        sectionIdentifier: \Competition.sectionIdentifier,
        sortDescriptors: [SortDescriptor(\Competition.date, order: .reverse)],
        animation: .default
    )
    private var competitions

    init(team: Team) {
        self.team = team
        guard !TestConfig.isRunningTests else {
            self._competitions = SectionedFetchRequest(
                sectionIdentifier: \Competition.sectionIdentifier,
                sortDescriptors: [SortDescriptor(\Competition.date, order: .reverse)],
                predicate: NSPredicate(value: false)
            )
            return
        }
        self._competitions = SectionedFetchRequest(
            sectionIdentifier: \Competition.sectionIdentifier,
            sortDescriptors: [SortDescriptor(\Competition.date, order: .reverse)],
            predicate: NSPredicate(format: "team == %@", team),
            animation: .default
        )
    }

    var body: some View {
        competitionList
            .toolbar {
                competitionToolbar
            }
            .sheet(isPresented: $competitionViewModel.showingAddCompetition) {
                AddCompetitionView()
                    .environmentObject(competitionViewModel)
            }
            .modifier(CompetitionAlerts())
    }

    // MARK: - List Content

    @ViewBuilder
    private var competitionList: some View {
        Group {
            if competitions.isEmpty {
                EmptyStateView(
                    brandIcon: .competition,
                    title: "No Competitions Yet",
                    message: "Add your first competition to start tracking your team's performance.",
                    actionTitle: "Create Competition",
                    action: { competitionViewModel.prepareForNewCompetition() }
                )
            } else {
                List {
                    overviewSection

                    ForEach(competitions) { section in
                        SwiftUI.Section(header: Text(section.id)) {
                            ForEach(section) { competition in
                                NavigationLink(value: competition) {
                                    CompetitionRowView(competition: competition)
                                }
                                .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                    Button(role: .destructive) {
                                        competitionViewModel.competitionPendingDeletion =
                                            competition
                                        competitionViewModel.showingDeleteAlert = true
                                    } label: {
                                        Label("Delete", systemImage: "trash")
                                    }
                                    .accessibilityHint("Swipe to delete this competition")

                                    Button {
                                        competitionViewModel.prepareForEdit(competition)
                                    } label: {
                                        Label("Edit", systemImage: "pencil")
                                    }
                                    .tint(AppConfiguration.Colors.primary)
                                    .accessibilityHint("Swipe to edit this competition")
                                }
                            }
                        }
                    }
                }
                .listStyle(.insetGrouped)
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
        // ⚡ Bolt: Use .joined() instead of .flatMap { $0 } to prevent intermediate array allocations
        Array(competitions.joined())
    }

    private var bestPlacement: Int16? {
        // ⚡ Bolt: Use .joined() for lazy sequence flattening
        competitions
            .joined()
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
                Label("Create Competition", systemImage: "plus")
            }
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
                            .accessibilityHidden(true)
                        Text(location)
                            .font(.caption)
                            .foregroundColor(.secondary)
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
        .accessibilityHint("Views competition details")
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
