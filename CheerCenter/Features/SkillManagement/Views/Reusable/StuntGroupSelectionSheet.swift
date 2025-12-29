import CoreData
import SwiftUI

struct StuntGroupSelectionSheet: View {
    let stuntGroups: [StuntGroup]
    let currentlyAssignedGroups: Set<StuntGroup>
    let onSelect: ([StuntGroup]) -> Void
    let onCancel: () -> Void

    @State private var searchText = ""
    @State private var selectedGroups: Set<StuntGroup> = []

    init(
        stuntGroups: [StuntGroup],
        currentlyAssignedGroups: Set<StuntGroup> = [],
        onSelect: @escaping ([StuntGroup]) -> Void,
        onCancel: @escaping () -> Void
    ) {
        self.stuntGroups = stuntGroups
        self.currentlyAssignedGroups = currentlyAssignedGroups
        self._selectedGroups = State(initialValue: currentlyAssignedGroups)
        self.onSelect = onSelect
        self.onCancel = onCancel
    }

    private var allGroups: [StuntGroup] {
        // Combine available groups and currently assigned groups, preventing duplicates
        let assignedIDs = Set(currentlyAssignedGroups.map { $0.objectID })
        let availableGroups = stuntGroups.filter { !assignedIDs.contains($0.objectID) }
        return (Array(currentlyAssignedGroups) + availableGroups).sorted {
            ($0.name ?? "") < ($1.name ?? "")
        }
    }

    private var filteredGroups: [StuntGroup] {
        let groups = allGroups
        if searchText.isEmpty {
            return groups
        } else {
            return groups.filter { group in
                (group.name ?? "").localizedCaseInsensitiveContains(searchText)
                    || (group.flyer?.name ?? "").localizedCaseInsensitiveContains(searchText)
                    || (group.mainBase?.name ?? "").localizedCaseInsensitiveContains(searchText)
                    || (group.sideBase?.name ?? "").localizedCaseInsensitiveContains(searchText)
                    || (group.spotter?.name ?? "").localizedCaseInsensitiveContains(searchText)
                    || (group.frontSpot?.name ?? "").localizedCaseInsensitiveContains(searchText)
            }
        }
    }

    var body: some View {
        NavigationStack {
            VStack {
                if allGroups.isEmpty {
                    VStack(spacing: 16) {
                        Image(systemName: "person.3.fill")
                            .font(.system(size: 48))
                            .foregroundColor(.secondary)
                        Text("No Stunt Groups")
                            .font(.title2)
                            .fontWeight(.bold)
                        Text("There are no stunt groups available to assign.")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    .padding()
                } else if filteredGroups.isEmpty {
                    VStack(spacing: 16) {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 48))
                            .foregroundColor(.secondary)
                        Text("No Results")
                            .font(.title2)
                            .fontWeight(.bold)
                        Text("No stunt groups found for \"\(searchText)\"")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    .padding()
                } else {
                    List(filteredGroups, id: \.objectID) { group in
                        let isSelected = selectedGroups.contains { $0.objectID == group.objectID }

                        Button {
                            toggleSelection(for: group)
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(group.name ?? "Unnamed Group")
                                        .font(.headline)
                                        .foregroundColor(.primary)

                                    Group {
                                        if let flyer = group.flyer {
                                            Text("Flyer: \(flyer.name ?? "Unknown")")
                                        }
                                        if let mainBase = group.mainBase {
                                            Text("Main Base: \(mainBase.name ?? "Unknown")")
                                        }
                                    }
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                }

                                Spacer()

                                Image(
                                    systemName: isSelected ? "checkmark.circle.fill" : "circle"
                                )
                                .foregroundColor(isSelected ? .blue : .gray)
                                .font(.title3)
                            }
                            .padding(.vertical, 4)
                            .contentShape(Rectangle())
                        }
                    }
                    .listStyle(.plain)
                }
            }
            .navigationTitle("Select Stunt Groups")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $searchText, prompt: "Search groups or athletes")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", action: onCancel)
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        onSelect(Array(selectedGroups))
                    }
                }
            }
        }
        .interactiveDismissDisabled()
    }

    private func toggleSelection(for group: StuntGroup) {
        if selectedGroups.contains(where: { $0.objectID == group.objectID }) {
            selectedGroups = selectedGroups.filter { $0.objectID != group.objectID }
        } else {
            selectedGroups.insert(group)
        }
    }
}
