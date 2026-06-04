import CoreData
import SwiftUI
import UIKit

struct StuntGroupSelectionSheet: View {
    let title: String
    let stuntGroups: [StuntGroup]
    let currentlyAssignedGroups: Set<StuntGroup>
    let targetName: String?
    let onSelect: ([StuntGroup]) -> Void
    let onCancel: () -> Void

    // Store all unique groups to display
    private let displayGroups: [StuntGroup]
    private let initialSelectedGroups: Set<StuntGroup>

    @State private var searchText = ""
    @State private var selectedGroups: Set<StuntGroup>

    init(
        title: String = "Assign Groups",
        stuntGroups: [StuntGroup],
        currentlyAssignedGroups: Set<StuntGroup> = [],
        targetName: String? = nil,
        onSelect: @escaping ([StuntGroup]) -> Void,
        onCancel: @escaping () -> Void
    ) {
        self.title = title
        self.stuntGroups = stuntGroups
        self.currentlyAssignedGroups = currentlyAssignedGroups
        self.targetName = targetName
        // Combine provided groups and initially selected groups to ensure all are visible
        let otherGroups = stuntGroups.filter { !currentlyAssignedGroups.contains($0) }
        let combined = (Array(currentlyAssignedGroups) + otherGroups).sorted {
            ($0.name ?? "") < ($1.name ?? "")
        }
        self.displayGroups = combined
        self.initialSelectedGroups = currentlyAssignedGroups
        self._selectedGroups = State(initialValue: currentlyAssignedGroups)
        self.onSelect = onSelect
        self.onCancel = onCancel
    }

    private var filteredGroups: [StuntGroup] {
        if searchText.isEmpty {
            return displayGroups
        } else {
            return displayGroups.filter { group in
                matchesSearchText(group: group, searchText: searchText)
            }
        }
    }
    
    private func matchesSearchText(group: StuntGroup, searchText: String) -> Bool {
        let groupName = group.name ?? ""
        let flyerName = group.flyer?.name ?? ""
        let mainBaseName = group.mainBase?.name ?? ""
        let sideBaseName = group.sideBase?.name ?? ""
        let spotterName = group.spotter?.name ?? ""
        let frontSpotName = group.frontSpot?.name ?? ""
        
        return groupName.localizedCaseInsensitiveContains(searchText)
            || flyerName.localizedCaseInsensitiveContains(searchText)
            || mainBaseName.localizedCaseInsensitiveContains(searchText)
            || sideBaseName.localizedCaseInsensitiveContains(searchText)
            || spotterName.localizedCaseInsensitiveContains(searchText)
            || frontSpotName.localizedCaseInsensitiveContains(searchText)
    }

    var body: some View {
        NavigationStack {
            contentView
                .scrollDismissesKeyboard(.interactively)
                .navigationTitle(title)
                .navigationBarTitleDisplayMode(.inline)
                .searchable(text: $searchText, prompt: "Search groups or athletes")
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel", action: onCancel)
                    }

                    ToolbarItem(placement: .confirmationAction) {
                        confirmButton
                    }
                }
        }
        .interactiveDismissDisabled(selectedGroups != initialSelectedGroups)
    }
    
    @ViewBuilder
    private var contentView: some View {
        if displayGroups.isEmpty {
            ListEmptyStateView(
                systemImage: "person.3.fill",
                title: "No Groups Found",
                message: "Create a stunt group to assign it."
            )
        } else if filteredGroups.isEmpty && !searchText.isEmpty {
            ListEmptyStateView(
                systemImage: "magnifyingglass",
                title: "No Results",
                message: "No stunt groups found for \"\(searchText)\""
            )
        } else {
            listView
        }
    }
    
    private var listView: some View {
        List {
            SwiftUI.Section(header: headerView, footer: footerView) {
                ForEach(filteredGroups, id: \.objectID) { group in
                    StuntGroupSelectionRow(
                        group: group,
                        isSelected: selectedGroups.contains(group),
                        onToggle: {
                            toggleSelection(for: group)
                        }
                    )
                }
            }
        }
        .listStyle(.plain)
    }
    
    private var confirmButton: some View {
        let isClearing = selectedGroups.isEmpty && !initialSelectedGroups.isEmpty
        let actionWord = initialSelectedGroups.isEmpty ? "Assign" : "Update"
        let buttonTitle: String
        if isClearing {
            buttonTitle = "Clear Assignments"
        } else if selectedGroups.isEmpty {
            buttonTitle = actionWord
        } else {
            buttonTitle = "\(actionWord) \(selectedGroups.count) Group\(selectedGroups.count == 1 ? "" : "s")"
        }
        
        return Button(buttonTitle) {
            onSelect(Array(selectedGroups))
        }
        .fontWeight(.bold)
        .disabled(selectedGroups.isEmpty && initialSelectedGroups.isEmpty)
    }

    private var headerView: some View {
        HStack {
            Text("\(selectedGroups.count) Selected")
            Spacer()
            if !filteredGroups.isEmpty {
                BulkSelectionButton(isSelectedAll: areAllSelected, action: toggleSelectAll)
            }
        }
        .textCase(nil)
        .font(.subheadline)
    }

    private var footerView: some View {
        Text("Selected groups will be assigned to \(targetName ?? "this skill").")
    }

    private var areAllSelected: Bool {
        !filteredGroups.isEmpty && filteredGroups.allSatisfy { group in
            selectedGroups.contains(group)
        }
    }

    private func toggleSelectAll() {
        if areAllSelected {
            // Only remove visible groups
            selectedGroups.subtract(filteredGroups)
        } else {
            // Only add visible groups
            selectedGroups.formUnion(filteredGroups)
        }
    }

    private func toggleSelection(for group: StuntGroup) {
        // Haptic is handled by the row
        if selectedGroups.contains(group) {
            selectedGroups.remove(group)
        } else {
            selectedGroups.insert(group)
        }
    }
}
