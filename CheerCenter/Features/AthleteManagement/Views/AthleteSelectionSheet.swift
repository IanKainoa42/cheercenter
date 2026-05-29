import CoreData
import SwiftUI
import UIKit

struct AthleteSelectionSheet: View {
    let title: String
    let footerText: String?
    let onSelect: ([Athlete]) -> Void
    let onCancel: () -> Void

    // Store all unique athletes to display
    private let displayAthletes: [Athlete]
    private let initialSelectedAthletes: Set<Athlete>

    @State private var localSelectedAthletes: Set<Athlete>
    @State private var searchText = ""

    init(
        title: String = "Assign Athletes",
        athletes: [Athlete],
        selectedAthletes: Set<Athlete> = [],
        footerText: String? = nil,
        onSelect: @escaping ([Athlete]) -> Void,
        onCancel: @escaping () -> Void
    ) {
        self.title = title
        self.footerText = footerText

        // Combine provided athletes and initially selected ones to ensure all are visible
        let otherAthletes = athletes.filter { !selectedAthletes.contains($0) }
        let combined = (Array(selectedAthletes) + otherAthletes).sorted {
            ($0.name ?? "") < ($1.name ?? "")
        }

        self.displayAthletes = combined
        self.initialSelectedAthletes = selectedAthletes
        self._localSelectedAthletes = State(initialValue: selectedAthletes)
        self.onSelect = onSelect
        self.onCancel = onCancel
    }

    private var filteredAthletes: [Athlete] {
        if searchText.isEmpty {
            return displayAthletes
        } else {
            return displayAthletes.filter { athlete in
                (athlete.name ?? "").localizedCaseInsensitiveContains(searchText)
            }
        }
    }

    var body: some View {
        NavigationStack {
            Group {
                if displayAthletes.isEmpty {
                    ListEmptyStateView(
                        systemImage: "person.slash",
                        title: "No athletes available",
                        message: "Add athletes to the team first"
                    )
                } else if filteredAthletes.isEmpty && !searchText.isEmpty {
                    ListEmptyStateView(
                        systemImage: "magnifyingglass",
                        title: "No Results",
                        message: "No athletes found for \"\(searchText)\""
                    )
                } else {
                    List {
                        SwiftUI.Section(
                            header: headerView,
                            footer: footerText.map { Text($0) }
                        ) {
                            ForEach(filteredAthletes, id: \.objectID) { athlete in
                                AthleteSelectionRow(
                                    athlete: athlete,
                                    isSelected: localSelectedAthletes.contains(athlete),
                                    onToggle: {
                                        toggleAthleteSelection(athlete)
                                    },
                                    selectionColor: AppConfiguration.Colors.primary,
                                    showFullName: true
                                )
                            }
                        }
                    }
                    .listStyle(.plain)
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $searchText, prompt: "Search athletes")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", action: onCancel)
                }

                ToolbarItem(placement: .confirmationAction) {
                    assignButton
                }
            }
            .interactiveDismissDisabled(hasChanges)
        }
    }

    private var headerView: some View {
        HStack {
            Text("\(localSelectedAthletes.count) Selected")
            Spacer()
            if !filteredAthletes.isEmpty {
                BulkSelectionButton(isSelectedAll: areAllSelected, action: toggleSelectAll)
            }
        }
        .textCase(nil)
        .font(.subheadline)
    }


    private var assignButton: some View {
        let isClearing = localSelectedAthletes.isEmpty && !initialSelectedAthletes.isEmpty
        let actionWord = initialSelectedAthletes.isEmpty ? "Assign" : "Update"
        let title: String
        if isClearing {
            title = "Clear Assignments"
        } else if localSelectedAthletes.isEmpty {
            title = actionWord
        } else {
            title = "\(actionWord) \(localSelectedAthletes.count) Athlete\(localSelectedAthletes.count == 1 ? "" : "s")"
        }

        return Button(title) {
            onSelect(Array(localSelectedAthletes))
        }
        .fontWeight(.bold)
        .disabled(localSelectedAthletes.isEmpty && initialSelectedAthletes.isEmpty)

    }

    private var hasChanges: Bool {
        localSelectedAthletes != initialSelectedAthletes
    }

    private var areAllSelected: Bool {
        !filteredAthletes.isEmpty && filteredAthletes.allSatisfy { localSelectedAthletes.contains($0) }
    }

    private func toggleSelectAll() {
        if areAllSelected {
            // Only remove visible athletes
            localSelectedAthletes.subtract(filteredAthletes)
        } else {
            // Only add visible athletes
            localSelectedAthletes.formUnion(filteredAthletes)
        }
    }

    private func toggleAthleteSelection(_ athlete: Athlete) {
        // Haptic handled by AthleteSelectionRow
        if localSelectedAthletes.contains(athlete) {
            localSelectedAthletes.remove(athlete)
        } else {
            localSelectedAthletes.insert(athlete)
        }
    }
}

#Preview {
    @MainActor func makePreview() -> some View {
        let context = PersistenceController.shared.container.viewContext
        let athlete1 = Athlete(context: context)
        athlete1.id = UUID()
        athlete1.name = "Sarah Johnson"

        let athlete2 = Athlete(context: context)
        athlete2.id = UUID()
        athlete2.name = "Mike Smith"

        return AthleteSelectionSheet(
            title: "Assign Athletes",
            athletes: [athlete1, athlete2],
            selectedAthletes: [],
            footerText: "Selected athletes will be assigned.",
            onSelect: { _ in },
            onCancel: {}
        )
    }
    return makePreview()
}
