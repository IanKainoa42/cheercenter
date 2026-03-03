import CoreData
import SwiftUI
import UIKit

struct StuntGroupSelectionSheet: View {
    let title: String
    let isUpdating: Bool
    let stuntGroups: [StuntGroup]
    let currentlyAssignedGroups: Set<StuntGroup>
    let targetName: String?
    let title: String
    let isUpdating: Bool
    let onSelect: ([StuntGroup]) -> Void
    let onCancel: () -> Void

    // Store all unique groups to display
    private let displayGroups: [StuntGroup]

    @State private var searchText = ""
    @State private var selectedGroups: Set<StuntGroup>

    init(
        title: String = "Assign Stunt Groups",
        isUpdating: Bool = false,
        stuntGroups: [StuntGroup],
        currentlyAssignedGroups: Set<StuntGroup> = [],
        targetName: String? = nil,
        title: String = "Assign Stunt Groups",
        isUpdating: Bool = false,
        onSelect: @escaping ([StuntGroup]) -> Void,
        onCancel: @escaping () -> Void
    ) {
        self.title = title
        self.isUpdating = isUpdating
        self.stuntGroups = stuntGroups
        self.currentlyAssignedGroups = currentlyAssignedGroups
        self.targetName = targetName
        self.title = title
        self.isUpdating = isUpdating
        // Combine provided groups and initially selected groups to ensure all are visible
        let selectedIDs = Set(currentlyAssignedGroups.map { $0.objectID })
        let otherGroups = stuntGroups.filter { !selectedIDs.contains($0.objectID) }
        let combined = (Array(currentlyAssignedGroups) + otherGroups).sorted {
            ($0.name ?? "") < ($1.name ?? "")
        }
        self.displayGroups = combined
        self._selectedGroups = State(initialValue: currentlyAssignedGroups)
        self.onSelect = onSelect
        self.onCancel = onCancel
    }

    private var filteredGroups: [StuntGroup] {
        if searchText.isEmpty {
            return displayGroups
        } else {
            return displayGroups.filter { group in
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
                if displayGroups.isEmpty {
                    EmptyStateView(
                        systemImage: "person.3.fill",
                        title: "No Groups Found",
                        message: "Create a stunt group to assign it."
                    )
                } else if filteredGroups.isEmpty {
                    EmptyStateView(
                        systemImage: "magnifyingglass",
                        title: "No Results",
                        message: "No stunt groups found for \"\(searchText)\""
                    )
                } else {
                    List {
                        Section(header: headerView, footer: footerView) {
                            ForEach(filteredGroups, id: \.objectID) { group in
                                StuntGroupSelectionRow(
                                    group: group,
                                    isSelected: selectedGroups.contains { $0.objectID == group.objectID },
                                    onToggle: {
                                        toggleSelection(for: group)
                                    }
                                )
                            }
                        }
                    }
                    .listStyle(.plain)
                    .scrollDismissesKeyboard(.interactively)
                }
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $searchText, prompt: "Search groups or athletes")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", action: onCancel)
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button(selectedGroups.isEmpty ? "Clear Assignments" : (isUpdating ? "Update (\(selectedGroups.count))" : "Assign (\(selectedGroups.count))")) {
                        onSelect(Array(selectedGroups))
                    }
                    .fontWeight(.bold)
                    .accessibilityLabel(selectedGroups.isEmpty ? "Clear all assignments" : "\(isUpdating ? "Update" : "Assign") \(selectedGroups.count) stunt group\(selectedGroups.count == 1 ? "" : "s")")
                }
            }
        }
        .interactiveDismissDisabled()
    }

    private var headerView: some View {
        HStack {
            Text("\(selectedGroups.count) Selected")
            Spacer()
            Button(action: toggleSelectAll) {
                Text(areAllSelected ? "Deselect All" : "Select All")
                    .font(.subheadline)
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
            }
        }
    }

    private var footerView: some View {
        Text("Selected groups will be assigned to \(targetName ?? "this skill").")
    }

    private var areAllSelected: Bool {
        !filteredGroups.isEmpty && filteredGroups.allSatisfy { group in
            selectedGroups.contains { $0.objectID == group.objectID }
        }
    }

    private func toggleSelectAll() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        if areAllSelected {
            // Only remove visible groups
            let visibleIDs = Set(filteredGroups.map { $0.objectID })
            selectedGroups = selectedGroups.filter { !visibleIDs.contains($0.objectID) }
        } else {
            // Only add visible groups
            for group in filteredGroups {
                selectedGroups.insert(group)
            }
        }
    }

    private func toggleSelection(for group: StuntGroup) {
        // Haptic is handled by the row
        if selectedGroups.contains(where: { $0.objectID == group.objectID }) {
            selectedGroups = selectedGroups.filter { $0.objectID != group.objectID }
        } else {
            selectedGroups.insert(group)
        }
    }
}
