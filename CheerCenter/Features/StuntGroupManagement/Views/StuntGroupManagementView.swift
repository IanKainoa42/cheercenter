import Foundation
import SwiftUI

struct StuntGroupManagementView: View {
    let team: Team
    @EnvironmentObject var stuntGroupViewModel: StuntGroupViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var showingAddStuntGroup = false
    @State private var showingDeleteError = false
    @State private var deleteErrorMessage = ""
    @State private var showingDeleteConfirmation = false
    @State private var stuntGroupToDelete: StuntGroup?

    var body: some View {
        VStack {
            if stuntGroupViewModel.viewState.isLoading {
                VStack(spacing: 16) {
                    ProgressView()
                        .scaleEffect(1.2)
                    Text("Loading stunt groups...")
                        .font(.body)
                        .foregroundColor(.secondary)
                }
                .padding(.vertical, 48)
            } else if stuntGroupViewModel.items.isEmpty {
                EmptyStateView(
                    systemImage: "person.3.fill",
                    title: "No Stunt Groups",
                    message: "Create stunt groups to organize your athletes for stunting",
                    actionTitle: "Add Stunt Group"
                ) {
                    showingAddStuntGroup = true
                }
            } else {
                VStack(spacing: 16) {
                    // Summary view
                    StuntGroupSummaryView(team: team)

                    List {
                        ForEach(stuntGroupViewModel.items, id: \.objectID) { stuntGroup in
                            // Prepare data for the card
                            // Note: We access skills via the relationship. In a real app, we might want to prefetch or use a VM helper.
                            // StuntGroup is an NSManagedObject. accessing .skills might fault.
                            // However, we are in a List, so faulting individually is okay for small lists.
                            let assignedSkills = (stuntGroup.skills as? Set<Skill> ?? [])
                                .sorted { ($0.name ?? "") < ($1.name ?? "") }

                            NavigationLink {
                                EditStuntGroupView(stuntGroup: stuntGroup, stuntGroupViewModel: stuntGroupViewModel)
                                    .environmentObject(stuntGroupViewModel)
                            } label: {
                                StuntGroupCard(
                                    stuntGroup: stuntGroup,
                                    assignedSkills: assignedSkills,
                                    memberCount: stuntGroup.filledPositionsCount
                                )
                            }
                            .buttonStyle(.plain)
                            .listRowSeparator(.hidden)
                            .listRowBackground(Color.clear) // Ensure the card background shows cleanly
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                Button(role: .destructive) {
                                    stuntGroupToDelete = stuntGroup
                                    showingDeleteConfirmation = true
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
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
                        Text("Are you sure you want to delete '\(group.name ?? "this group")'? This action cannot be undone.")
                    }
                }
            }
        }
        .navigationTitle("Stunt Groups")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button("Done") {
                    dismiss()
                }
            }

            ToolbarItem(placement: .navigationBarTrailing) {
                Button("Add") {
                    showingAddStuntGroup = true
                }
            }
        }
        .sheet(isPresented: $showingAddStuntGroup) {
            AddStuntGroupView(team: team, stuntGroupViewModel: stuntGroupViewModel)  // Pass team and VM
        }
        .onAppear {
            // Ensure data is loaded for this team
            stuntGroupViewModel.setTeam(team)
        }
        .alert("Error", isPresented: $showingDeleteError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(deleteErrorMessage)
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
                        Text("\(filledPositions)/\(StuntPosition.all.count) positions filled")
                            .font(.caption)
                            .foregroundColor(
                                filledPositions == StuntPosition.all.count ? .green : .orange)
                    }
                    Spacer()

                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                // Show all positions with clear visual indicators
                StuntGroupMemberGrid(stuntGroup: stuntGroup)
            }
            .padding(.vertical, 8)
            .padding(.horizontal, 12)
            .background(Color.gray.opacity(0.1))
            .cornerRadius(12)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(stuntGroup.name ?? "Unnamed Group"), \(stuntGroup.filledPositionsCount) of \(StuntPosition.all.count) positions filled")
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
                        .foregroundColor(completionPercentage == 1.0 ? .green : .orange)

                    Text("\(filledPositions)/\(totalPositions) positions")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            // Progress bar
            ProgressView(value: completionPercentage)
                .progressViewStyle(
                    LinearProgressViewStyle(tint: completionPercentage == 1.0 ? .green : .orange)
                )
                .scaleEffect(x: 1, y: 2, anchor: .center)
                .accessibilityLabel("Stunt group completion")

            // Missing positions indicator
            if missingPositions > 0 {
                HStack {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundColor(.orange)
                        .accessibilityHidden(true)
                    Text(
                        "\(missingPositions) position\(missingPositions == 1 ? "" : "s") still need\(missingPositions == 1 ? "s" : "") to be filled"
                    )
                    .font(.caption)
                    .foregroundColor(.orange)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Color.orange.opacity(0.1))
                .cornerRadius(8)
            } else {
                HStack {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.green)
                        .accessibilityHidden(true)
                    Text("All positions filled!")
                        .font(.caption)
                        .foregroundColor(.green)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Color.green.opacity(0.1))
                .cornerRadius(8)
            }
        }
        .padding()
        .background(Color.gray.opacity(0.1))
        .cornerRadius(12)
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
