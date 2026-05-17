//
//  PracticeSessionDetailView.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import CoreData
import SwiftUI

struct PracticeSessionDetailView: View {
    // The session is now passed directly
    let session: PracticeSession

    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var skillViewModel: SkillViewModel
    @EnvironmentObject var stuntGroupViewModel: StuntGroupViewModel
    @EnvironmentObject var practiceSessionViewModel: PracticeTrackerViewModel

    private enum ActiveSheet: Identifiable {
        case assignment(Skill)

        var id: String {
            switch self {
            case .assignment(let skill): return "assignment-\(skill.objectID)"
            }
        }
    }

    @State private var activeSheet: ActiveSheet?

    // ⚡ Bolt Performance Optimization:
    // Extracting DateFormatter into a static property prevents expensive, repeated
    // allocations inside the navigationTitleString computed property, which is evaluated
    // frequently during SwiftUI rendering cycles. This reduces overhead from repeated allocations.
    private static let titleDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return formatter
    }()

    private var navigationTitleString: String {
        if let date = session.date {
            return Self.titleDateFormatter.string(from: date) + " Session"
        }
        return "Session Details"
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                SessionSummaryView(
                    totals: practiceSessionViewModel.detailTotals,
                    skillSummaries: practiceSessionViewModel.detailSkillSummaries,
                    focus: session.focus,
                    notes: session.notes
                )

                if let executionScore = session.executionScore {
                    ExecutionScoreSummaryView(scoreSheet: executionScore)
                }

                RunThroughExplanationView()

                SkillsGroupsView(
                    groupedSkills: practiceSessionViewModel.detailGroupedSkills.map {
                        ($0.name, $0.skills)
                    },
                    performances: practiceSessionViewModel.performances(for:),
                    saveAction: practiceSessionViewModel.saveChanges,
                    onAssign: { skill in
                        activeSheet = .assignment(skill)
                    }
                )

                if !practiceSessionViewModel.archivedPerformances.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Archived Skills")
                            .font(.title3.weight(.semibold))
                        ForEach(
                            practiceSessionViewModel.archivedPerformances, id: \.objectID
                        ) { performance in
                            PerformanceRow(
                                performance: performance,
                                saveAction: practiceSessionViewModel.saveChanges,
                                label: performance.displaySkillName
                            )
                        }
                    }
                    .padding()
                    .background(
                        RoundedRectangle(cornerRadius: AppConfiguration.UI.largeCornerRadius, style: .continuous)
                            .fill(Color.gray.opacity(0.2))
                    )
                }
            }
            .padding()
        }
        .navigationTitle(navigationTitleString)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                StatusLegendButton {
                    PerformanceStatusLegendView(showAllStatuses: true)
                }
                Button {
                    Task {
                        if let sessionToSeed = practiceSessionViewModel.selectedSession {
                            await practiceSessionViewModel.seedPerformances(
                                for: sessionToSeed)
                        }
                    }
                } label: {
                    Label("Sync Assignments", systemImage: "arrow.triangle.2.circlepath")
                }
            }
        }
        .task {
            // Update the view model's selected session to match navigation
            practiceSessionViewModel.selectedSession = session
            // This task runs when the view appears and is automatically cancelled on disappear.
            await practiceSessionViewModel.loadDataForDetailView(seedIfEmpty: true)
        }
        .onChange(of: activeSheet == nil) { _, isDismissed in
            if isDismissed {
                Task { await practiceSessionViewModel.refreshDataForDetailView() }
            }
        }
        .sheet(item: $activeSheet) { sheet in
            switch sheet {
            case .assignment(let skill):
                SkillAssignmentView(
                    skill: skill,
                    forceStuntGroupAssignment: skillViewModel.isStuntOrTossSkill(skill)
                )
                .environmentObject(skillViewModel)
                .environmentObject(stuntGroupViewModel)
            }
        }
        .overlay {
            if practiceSessionViewModel.viewState.isLoading {
                LoadingOverlayView(message: "Syncing...")
            }
        }
    }
}
