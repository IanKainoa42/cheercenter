import Foundation
import SwiftUI

struct StuntGroupManagementView: View {
    let team: Team
    @EnvironmentObject var stuntGroupViewModel: StuntGroupViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var showingAddStuntGroup = false
    @State private var stuntGroupToEdit: StuntGroup?
    @State private var showingDeleteError = false
    @State private var deleteErrorMessage = ""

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
                            Button {
                                stuntGroupToEdit = stuntGroup
                            } label: {
                                StuntGroupManagementRowView(stuntGroup: stuntGroup)
                            }
                            .buttonStyle(.plain)
                            .listRowSeparator(.hidden)
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                Button(role: .destructive) {
                                    Task {
                                        await deleteStuntGroup(stuntGroup)
                                    }
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }

                                Button {
                                    stuntGroupToEdit = stuntGroup
                                } label: {
                                    Label("Edit", systemImage: "pencil")
                                }
                                .tint(.blue)
                            }
                            .contextMenu {
                                Button {
                                    DispatchQueue.main.async {
                                        stuntGroupToEdit = stuntGroup
                                    }
                                } label: {
                                    Label("Edit Stunt Group", systemImage: "pencil")
                                }

                                Button(role: .destructive) {
                                    Task {
                                        await deleteStuntGroup(stuntGroup)
                                    }
                                } label: {
                                    Label("Delete Stunt Group", systemImage: "trash")
                                }
                            }
                        }
                    }
                    .listStyle(.plain)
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
        .sheet(item: $stuntGroupToEdit) { stuntGroup in
            NavigationStack {
                EditStuntGroupView(stuntGroup: stuntGroup, stuntGroupViewModel: stuntGroupViewModel)
                    .environmentObject(stuntGroupViewModel)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Cancel") {
                                stuntGroupToEdit = nil
                            }
                        }
                    }
            }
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
                LazyVGrid(
                    columns: [
                        GridItem(.flexible()),
                        GridItem(.flexible()),
                    ], spacing: 8
                ) {
                    ForEach(StuntPosition.all, id: \.key) { position in
                        PositionSlotView(
                            positionKey: position.key,
                            positionName: position.title,
                            iconName: position.icon,
                            color: position.color,
                            stuntGroup: stuntGroup
                        )
                    }
                }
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

struct PositionSlotView: View {
    let positionKey: String
    let positionName: String
    let iconName: String
    let color: Color
    let stuntGroup: StuntGroup

    private var athlete: Athlete? {
        let relationship = stuntGroup.athlete(for: positionKey)
        guard let athlete = relationship else {
            // Only log in debug mode to reduce noise
            #if DEBUG
                AppLogger.warning(
                    "Warning: Expected Athlete object but got \(type(of: relationship)) in StuntGroupManagementView",
                    category: .ui)
            #endif
            return nil
        }

        // Validate the athlete object is safe to use
        guard CoreDataSafetyUtils.isValidObject(athlete) else {
            // Only log in debug mode to reduce noise
            #if DEBUG
                AppLogger.warning(
                    "Warning: Invalid Athlete object in StuntGroupManagementView", category: .ui)
            #endif
            return nil
        }

        return athlete
    }

    private var isFilled: Bool {
        athlete != nil
    }

    private var isRequired: Bool {
        StuntPosition.all.first { $0.key == positionKey }?.isRequired ?? false
    }

    private var backgroundColor: Color {
        if isFilled {
            return color.opacity(0.1)
        } else if isRequired {
            return Color.red.opacity(0.1)
        } else {
            return Color.gray.opacity(0.05)
        }
    }

    private var borderColor: Color {
        if isFilled {
            return color.opacity(0.3)
        } else if isRequired {
            return Color.red.opacity(0.3)
        } else {
            return Color.gray.opacity(0.2)
        }
    }

    private var accessibilityLabelText: String {
        let status: String
        if let athlete = athlete {
            status = athlete.name ?? "Unknown"
        } else if isRequired {
            status = "Missing"
        } else {
            status = "Empty"
        }
        return "\(positionName): \(status)"
    }

    var body: some View {
        // Resolve athlete once to avoid repeated Core Data validation calls
        let currentAthlete = self.athlete
        let hasAthlete = currentAthlete != nil
        let isMissingRequired = !hasAthlete && isRequired

        return VStack(spacing: 4) {
            HStack {
                Image(systemName: hasAthlete ? iconName : "person.circle.slash")
                    .foregroundColor(hasAthlete ? color : (isMissingRequired ? .red : .secondary))
                    .font(.system(size: 16, weight: .medium))
                    .accessibilityHidden(true)

                Text(positionName)
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundColor(hasAthlete ? .primary : .secondary)

                Spacer()
            }

            if let athlete = currentAthlete {
                Text(AthleteNameFormatter.shortName(for: athlete))
                    .font(.caption2)
                    .foregroundColor(color)
                    .lineLimit(1)
            } else {
                if isRequired {
                    Text("Missing")
                        .font(.caption2)
                        .foregroundColor(.red)
                        .italic()
                } else {
                    Text("None")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding(.vertical, 6)
        .padding(.horizontal, 8)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(backgroundColor)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(borderColor, lineWidth: 1)
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityLabelText)
        .accessibilityAddTraits(.isStaticText)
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
