import SwiftUI

struct TeamRosterView: View {
    @ObservedObject var viewModel: TeamRosterViewModel
    @State private var showingAddAthlete = false
    @State private var newAthleteName = ""
    @State private var showingCreateGroup = false

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 16) {
                athletesSection
                stuntGroupsSection
            }
            .padding(16)
        }
        .background(RedesignColors.background)
        .navigationTitle("Team Roster")
        .navigationBarTitleDisplayMode(.inline)
        .alert("Add Athlete", isPresented: $showingAddAthlete) {
            TextField("Name", text: $newAthleteName)
                .autocorrectionDisabled()
            Button("Add") {
                let name = newAthleteName.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !name.isEmpty else { return }
                Task {
                    await viewModel.addAthlete(name: name)
                }
                newAthleteName = ""
            }
            Button("Cancel", role: .cancel) {
                newAthleteName = ""
            }
        }
    }

    // MARK: - Sections

    private var athletesSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Athletes (\(viewModel.athletes.count))")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(RedesignColors.textSecondary)
                    .textCase(.uppercase)
                    .kerning(0.5)

                Spacer()

                Button {
                    showingAddAthlete = true
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .foregroundColor(RedesignColors.stunts)
                        .font(.system(size: 20))
                }
                .accessibilityLabel("Add Athlete")
            }

            if viewModel.athletes.isEmpty {
                emptyState(message: "No athletes yet. Tap + to add one.")
            } else {
                ForEach(viewModel.athletes) { athlete in
                    AthleteRowView(athlete: athlete)
                        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                            Button(role: .destructive) {
                                Task { await viewModel.deleteAthlete(athlete) }
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                }
            }
        }
    }

    private var stuntGroupsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Stunt Groups (\(viewModel.stuntGroups.count))")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(RedesignColors.textSecondary)
                    .textCase(.uppercase)
                    .kerning(0.5)

                Spacer()

                Button {
                    showingCreateGroup = true
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .foregroundColor(RedesignColors.stunts)
                        .font(.system(size: 20))
                }
                .accessibilityLabel("Create Stunt Group")
            }

            if viewModel.stuntGroups.isEmpty {
                emptyState(message: "No stunt groups configured. Tap + to create one.")
            } else {
                ForEach(viewModel.stuntGroups) { group in
                    StuntGroupCardView(stuntGroup: group)
                        .buttonStyle(.plain)
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                }
            }
        }
        .sheet(isPresented: $showingCreateGroup) {
            CreateStuntGroupSheet(
                athletes: viewModel.athletes,
                onCreate: { name, flyer, mainBase, sideBase, frontSpot, spotter in
                    Task {
                        await viewModel.createStuntGroup(
                            name: name,
                            flyer: flyer,
                            mainBase: mainBase,
                            sideBase: sideBase,
                            frontSpot: frontSpot,
                            spotter: spotter
                        )
                    }
                    showingCreateGroup = false
                },
                onCancel: { showingCreateGroup = false }
            )
            .presentationDetents([.medium])
            .presentationBackground(RedesignColors.cardBackground)
        }
    }

    // MARK: - Helpers

    private func emptyState(message: String) -> some View {
        Text(message)
            .font(.system(size: 14))
            .foregroundColor(RedesignColors.textTertiary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, 8)
    }
}
