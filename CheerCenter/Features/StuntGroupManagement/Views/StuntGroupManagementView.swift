import Foundation
import SwiftUI

struct StuntGroupManagementView: View {
    let team: Team
    @EnvironmentObject var stuntGroupViewModel: StuntGroupViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.isPresented) private var isPresented
    @State private var showingAddStuntGroup = false
    @State private var showingDeleteError = false
    @State private var deleteErrorMessage = ""
    @State private var showingDeleteConfirmation = false
    @State private var stuntGroupToDelete: StuntGroup?

    var body: some View {
        VStack {
            if stuntGroupViewModel.viewState.isLoading {
                loadingView
            } else if stuntGroupViewModel.items.isEmpty {
                emptyStateView
            } else {
                stuntGroupListView
            }
        }
        .navigationTitle("Stunt Groups")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if isPresented {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }

            ToolbarItem(placement: .navigationBarTrailing) {
                Button("Add") {
                    showingAddStuntGroup = true
                }
            }
        }
        .sheet(isPresented: $showingAddStuntGroup) {
            AddStuntGroupView(team: team, stuntGroupViewModel: stuntGroupViewModel)
        }
        .navigationDestination(for: StuntGroup.self) { stuntGroup in
            EditStuntGroupView(stuntGroup: stuntGroup, stuntGroupViewModel: stuntGroupViewModel)
        }
        .onAppear {
            stuntGroupViewModel.setTeam(team)
        }
        .alert("Error", isPresented: $showingDeleteError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(deleteErrorMessage)
        }
    }

    private var loadingView: some View {
        LoadingStateView(
            message: "Loading stunt groups..."
        )
        .padding(.vertical, 48)
    }

    private var emptyStateView: some View {
        EmptyStateView(
            systemImage: "person.3.fill",
            title: "No Stunt Groups",
            message: "Create stunt groups to organize your athletes for stunting",
            actionTitle: "Add Stunt Group"
        ) {
            showingAddStuntGroup = true
        }
    }

    private var stuntGroupListView: some View {
        VStack(spacing: AppConfiguration.UI.mediumPadding) {
            StuntGroupSummaryView(team: team)

            List {
                ForEach(stuntGroupViewModel.items, id: \.objectID) { stuntGroup in
                    stuntGroupRow(for: stuntGroup)
                }
            }
            .listStyle(.plain)
            .confirmationDialog(
                "Delete Stunt Group",
                isPresented: $showingDeleteConfirmation,
                titleVisibility: .visible,
                presenting: stuntGroupToDelete
            ) { group in
                Button("Delete", role: .destructive) {
                    Task {
                        await deleteStuntGroup(group)
                    }
                }
                Button("Cancel", role: .cancel) {}
            } message: { group in
                Text(
                    "Are you sure you want to delete '\(group.name ?? "this group")'? This action cannot be undone."
                )
            }
        }
    }

    @ViewBuilder
    private func stuntGroupRow(for stuntGroup: StuntGroup) -> some View {
        StuntGroupCard(
            stuntGroup: stuntGroup,
            routine: team.routine,
            stuntGroupViewModel: stuntGroupViewModel
        ) {
            stuntGroupToDelete = stuntGroup
            showingDeleteConfirmation = true
        }
        .buttonStyle(.plain)
        .listRowSeparator(.hidden)
        .listRowBackground(Color.clear)
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            Button(role: .destructive) {
                stuntGroupToDelete = stuntGroup
                showingDeleteConfirmation = true
            } label: {
                Label("Delete", systemImage: "trash")
            }
            .accessibilityHint("Swipe to delete this stunt group")
        }
        .contextMenu {
            Button(role: .destructive) {
                stuntGroupToDelete = stuntGroup
                showingDeleteConfirmation = true
            } label: {
                Label("Delete", systemImage: "trash")
            }
        }
    }

    private func deleteStuntGroup(_ stuntGroup: StuntGroup) async {
        do {
            try await stuntGroupViewModel.deleteStuntGroup(stuntGroup)
        } catch {
            deleteErrorMessage = "Failed to delete stunt group: \(error.localizedDescription)"
            showingDeleteError = true
            AppLogger.error(
                "Failed to delete stunt group: \(error.localizedDescription)", category: .ui
            )
        }
    }
}

struct StuntGroupManagementRowView: View {
    let stuntGroup: StuntGroup
    @EnvironmentObject var stuntGroupViewModel: StuntGroupViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(stuntGroup.name ?? "Unnamed Group")
                        .font(.headline)
                        .foregroundColor(.primary)

                    // Show completion status
                    let filledPositions = stuntGroup.filledPositionsCount
                    let isComplete = filledPositions == StuntPosition.all.count
                    Text(isComplete ? "Complete (\(filledPositions)/\(StuntPosition.all.count))" : "In Progress (\(filledPositions)/\(StuntPosition.all.count))")
                        .font(.caption)
                        .foregroundColor(
                            isComplete ? AppConfiguration.Colors.success : AppConfiguration.Colors.warning)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(isComplete ? AppConfiguration.Colors.success.opacity(0.1) : AppConfiguration.Colors.warning.opacity(0.1))
                        .clipShape(Capsule())
                }
                Spacer()

                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            // Show all positions with clear visual indicators
            StuntGroupMemberGrid(stuntGroup: stuntGroup)
        }
        .padding(.vertical, AppConfiguration.UI.smallPadding)
        .padding(.horizontal, AppConfiguration.UI.mediumPadding)
        .background(AppConfiguration.Colors.secondaryBackground)
        .cornerRadius(AppConfiguration.UI.mediumCornerRadius)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(
            "\(stuntGroup.name ?? "Unnamed Group"), \(stuntGroup.filledPositionsCount) of \(StuntPosition.all.count) positions filled"
        )
        .accessibilityHint("Double tap to edit this stunt group")
    }
}

struct StuntGroupSummaryView: View {
    let team: Team
    @EnvironmentObject var stuntGroupViewModel: StuntGroupViewModel

    private var stuntGroups: [StuntGroup] {
        stuntGroupViewModel.items
    }

    private var totalPositions: Int {
        stuntGroups.count * StuntPosition.all.count
    }

    private var filledPositions: Int {
        stuntGroups.reduce(0) { $0 + $1.filledPositionsCount }
    }

    private var completionPercentage: Double {
        guard totalPositions > 0 else { return 0 }
        return Double(filledPositions) / Double(totalPositions)
    }

    private var missingPositions: Int {
        totalPositions - filledPositions
    }

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Team Overview")
                        .font(.headline)
                        .fontWeight(.semibold)

                    Text("\(stuntGroups.count) stunt group\(stuntGroups.count == 1 ? "" : "s")")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 4) {
                    Text("\(Int(completionPercentage * 100))% Complete")
                        .font(.headline)
                        .fontWeight(.semibold)
                        .foregroundColor(completionPercentage == 1.0 ? AppConfiguration.Colors.success : AppConfiguration.Colors.warning)

                    Text("\(filledPositions)/\(totalPositions) positions")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            // Progress bar
            ProgressView(value: completionPercentage)
                .progressViewStyle(
                    LinearProgressViewStyle(tint: completionPercentage == 1.0 ? AppConfiguration.Colors.success : AppConfiguration.Colors.warning)
                )
                .scaleEffect(x: 1, y: 2, anchor: .center)
                .accessibilityLabel("Stunt group completion")

            // Missing positions indicator
            if missingPositions > 0 {
                HStack {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundColor(AppConfiguration.Colors.warning)
                        .accessibilityHidden(true)
                    Text(
                        "\(missingPositions) position\(missingPositions == 1 ? "" : "s") still need\(missingPositions == 1 ? "s" : "") to be filled"
                    )
                    .font(.caption)
                    .foregroundColor(AppConfiguration.Colors.warning)
                }
                .padding(.horizontal, AppConfiguration.UI.mediumPadding)
                .padding(.vertical, 6)
                .background(AppConfiguration.Colors.warning.opacity(0.1))
                .cornerRadius(AppConfiguration.UI.smallCornerRadius)
            } else {
                HStack {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(AppConfiguration.Colors.success)
                        .accessibilityHidden(true)
                    Text("All positions filled!")
                        .font(.caption)
                        .foregroundColor(AppConfiguration.Colors.success)
                }
                .padding(.horizontal, AppConfiguration.UI.mediumPadding)
                .padding(.vertical, 6)
                .background(AppConfiguration.Colors.success.opacity(0.1))
                .cornerRadius(AppConfiguration.UI.smallCornerRadius)
            }
        }
        .padding()
        .background(AppConfiguration.Colors.secondaryBackground)
        .cornerRadius(AppConfiguration.UI.mediumCornerRadius)
    }
}

#Preview {
    StuntGroupManagementViewPreview()
}

private struct StuntGroupManagementViewPreview: View {
    let team: Team

    init() {
        let context = PersistenceController.shared.container.viewContext
        let team = Team(context: context)
        team.id = UUID()
        team.name = "Sample Team"
        team.createdDate = Date()
        self.team = team
    }

    var body: some View {
        StuntGroupManagementView(team: team)
            .environmentObject(StuntGroupViewModel())
    }
}
