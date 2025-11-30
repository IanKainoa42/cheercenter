import CoreData
import SwiftUI

struct StuntGroupSelectionSheet: View {
    let stuntGroups: [StuntGroup]
    let onSelect: (StuntGroup) -> Void
    let onCancel: () -> Void

    @State private var searchText = ""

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
                        Button {
                            onSelect(group)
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

                                Image(systemName: "plus.circle")
                                    .foregroundColor(.blue)
                            }
                            .padding(.vertical, 4)
                        }
                    }
                    .listStyle(.plain)
                }
            }
            .navigationTitle("Select Stunt Group")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $searchText, prompt: "Search groups or athletes")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", action: onCancel)
                }
            }
        }
    }
}
