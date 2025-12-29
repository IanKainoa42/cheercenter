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
        self.onSelect = onSelect
        self.onCancel = onCancel
    }

    private var filteredGroups: [StuntGroup] {
        if searchText.isEmpty {
            return stuntGroups
        } else {
            return stuntGroups.filter { group in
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
                if stuntGroups.isEmpty {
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
                        let isAssigned = currentlyAssignedGroups.contains(group)
                        let isSelected = selectedGroups.contains(group)

                        Button {
                            if !isAssigned {
                                toggleSelection(for: group)
                            }
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(group.name ?? "Unnamed Group")
                                        .font(.headline)
                                        .foregroundColor(isAssigned ? .secondary : .primary)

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

                                if isAssigned {
                                    Text("Assigned")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 4)
                                        .background(Color.secondary.opacity(0.1))
                                        .cornerRadius(4)
                                } else {
                                    Image(
                                        systemName: isSelected ? "checkmark.circle.fill" : "circle"
                                    )
                                    .foregroundColor(isSelected ? .blue : .gray)
                                    .font(.title3)
                                }
                            }
                            .padding(.vertical, 4)
                            .contentShape(Rectangle())
                        }
                        .disabled(isAssigned)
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
        if selectedGroups.contains(group) {
            selectedGroups.remove(group)
        } else {
            selectedGroups.insert(group)
        }
    }
}
