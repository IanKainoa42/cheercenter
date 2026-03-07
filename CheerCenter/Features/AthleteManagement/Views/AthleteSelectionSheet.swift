import CoreData
import SwiftUI
import UIKit

struct AthleteSelectionSheet: View {
    let title: String
    let isUpdating: Bool
    let footerText: String?
    let onSelect: ([Athlete]) -> Void
    let onCancel: () -> Void

    // Store all unique athletes to display
    private let displayAthletes: [Athlete]

    @State private var localSelectedAthletes: Set<Athlete>
    @State private var searchText = ""

    init(
        title: String = "Assign Athletes",
        isUpdating: Bool = false,
        athletes: [Athlete],
        selectedAthletes: Set<Athlete> = [],
        footerText: String? = nil,
        onSelect: @escaping ([Athlete]) -> Void,
        onCancel: @escaping () -> Void
    ) {
        self.title = isUpdating ? "Modify Athletes" : "Assign Athletes"
        self.isUpdating = isUpdating
        self.footerText = footerText

        // Combine provided athletes and initially selected ones to ensure all are visible
        let selectedIDs = Set(selectedAthletes.map { $0.objectID })
        let otherAthletes = athletes.filter { !selectedIDs.contains($0.objectID) }
        let combined = (Array(selectedAthletes) + otherAthletes).sorted {
            ($0.name ?? "") < ($1.name ?? "")
        }

        self.displayAthletes = combined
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
                    EmptyStateView(
                        systemImage: "person.slash",
                        title: "No athletes available",
                        message: "Add athletes to the team first"
                    )
                } else if filteredAthletes.isEmpty {
                    EmptyStateView(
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
                    .listStyle(PlainListStyle())
                    .scrollDismissesKeyboard(.interactively)
                }
            }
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
            .interactiveDismissDisabled()
        }
    }

    private var headerView: some View {
        HStack {
            Text("\(localSelectedAthletes.count) Selected")
            Spacer()
            Button(action: toggleSelectAll) {
                Text(areAllSelected ? "Deselect All" : "Select All")
                    .font(.subheadline)
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
            }
        }
    }

    private var assignButton: some View {
        Button(localSelectedAthletes.isEmpty ? (isUpdating ? "Clear Assignments" : "Done") : (isUpdating ? "Update (\(localSelectedAthletes.count))" : "Assign (\(localSelectedAthletes.count))")) {
            onSelect(Array(localSelectedAthletes))
        }
        .fontWeight(.bold)
        .accessibilityLabel(localSelectedAthletes.isEmpty ? (isUpdating ? "Clear all assignments" : "Done assigning athletes") : (isUpdating ? "Update \(localSelectedAthletes.count) athlete\(localSelectedAthletes.count == 1 ? "" : "s")" : "Assign \(localSelectedAthletes.count) athlete\(localSelectedAthletes.count == 1 ? "" : "s")"))
    }

    private var areAllSelected: Bool {
        !filteredAthletes.isEmpty && filteredAthletes.allSatisfy { localSelectedAthletes.contains($0) }
    }

    private func toggleSelectAll() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        if areAllSelected {
            // Only remove visible athletes
            let visibleIDs = Set(filteredAthletes.map { $0.objectID })
            localSelectedAthletes = localSelectedAthletes.filter { !visibleIDs.contains($0.objectID) }
        } else {
            // Only add visible athletes
            for athlete in filteredAthletes {
                localSelectedAthletes.insert(athlete)
            }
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
            isUpdating: false,
            athletes: [athlete1, athlete2],
            selectedAthletes: [],
            footerText: "Selected athletes will be assigned.",
            onSelect: { _ in },
            onCancel: {}
        )
    }
    return makePreview()
}
