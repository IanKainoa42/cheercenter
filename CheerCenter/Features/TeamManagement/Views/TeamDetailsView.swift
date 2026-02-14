import CoreData
import SwiftUI

struct TeamDetailsView: View {
    let team: Team
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext

    @State private var teamName = ""
    @State private var selectedLevel = 1
    @State private var selectedDivision = ""
    @State private var selectedTier = ""
    @State private var selectedSizeClass = ""
    @State private var isLoading = false
    @State private var errorMessage: String?
    @FocusState private var isTextFieldFocused: Bool

    let availableLevels = Array(1...7)
    let availableDivisions = [
        "Elite Club", "Elite International", "Prep", "Novice", "CheerABILITIES", "Worlds",
    ]
    let availableTiers = ["Elite", "Premier", "Worlds", "Open", "Other"]
    let availableAgeDivisions = [
        "Tiny", "Mini", "Youth", "Youth Flex", "Junior", "Junior Flex", "Senior", "Senior Open",
        "Senior Open Coed", "U16", "U16 Coed", "U18", "U18 Coed", "International Open", "EA Novice",
        "EA Intermediate", "EA Elite", "Senior Coed", "U18 NT", "U18 Coed NT",
    ]  // Renamed to availableDivisions
    let availableSizeClasses = [
        "XSmall (5–16)", "Small (17–22)", "Medium (23–30)", "Large (31–38)",
    ]

    var canSubmit: Bool {
        !teamName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !isLoading
    }

    private func validate() -> Bool {
        let trimmedName = teamName.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmedName.isEmpty {
            errorMessage = "Team name is required"
            return false
        }

        if teamName.localizedCaseInsensitiveContains("Seeded Team") {
            errorMessage = "Please enter a real team name instead of a placeholder."
            return false
        }

        errorMessage = nil
        return true
    }

    var body: some View {
        SwiftUI.Form {
            SwiftUI.Section("Team Information") {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        TextField("Team Name", text: $teamName)
                            .textInputAutocapitalization(.words)
                            .autocorrectionDisabled()
                            .submitLabel(.done)
                            .focused($isTextFieldFocused)
                            .onSubmit {
                                if validate() {
                                    Task {
                                        await saveTeam()
                                    }
                                }
                            }

                        if !teamName.isEmpty {
                            Button {
                                teamName = ""
                                isTextFieldFocused = true
                            } label: {
                                Image(systemName: "multiply.circle.fill")
                                    .foregroundColor(.secondary)
                            }
                            .buttonStyle(.borderless)
                            .accessibilityLabel("Clear team name")
                        }
                    }

                    if let errorMessage = errorMessage {
                        Text(errorMessage)
                            .font(.caption)
                            .foregroundColor(AppConfiguration.Colors.error)
                    }
                }
            }

            SwiftUI.Section("Competition Details") {
                Picker("Level", selection: $selectedLevel) {
                    ForEach(availableLevels, id: \.self) { level in
                        Text("Level \(level)").tag(level)
                    }
                }
                .pickerStyle(MenuPickerStyle())

                Picker("Tier", selection: $selectedTier) {
                    Text("Select Tier").tag("")
                    ForEach(availableTiers, id: \.self) { tier in
                        Text(tier).tag(tier)
                    }
                }
                .pickerStyle(MenuPickerStyle())

                Picker("Division", selection: $selectedDivision) {
                    Text("Select Age Division").tag("")
                    ForEach(availableAgeDivisions, id: \.self) { ageDivision in
                        Text(ageDivision).tag(ageDivision)
                    }
                }
                .pickerStyle(MenuPickerStyle())

                Picker("Size Class", selection: $selectedSizeClass) {
                    Text("Select Size Class").tag("")
                    ForEach(availableSizeClasses, id: \.self) { sizeClass in
                        Text(sizeClass).tag(sizeClass)
                    }
                }
                .pickerStyle(MenuPickerStyle())
            }

            SwiftUI.Section("Team Statistics") {
                HStack {
                    Text("Athletes")
                    Spacer()
                    Text("\(team.athletes?.count ?? 0)")
                        .foregroundColor(.secondary)
                }

                HStack {
                    Text("Stunt Groups")
                    Spacer()
                    Text("\(team.stuntGroups?.count ?? 0)")
                        .foregroundColor(.secondary)
                }

                HStack {
                    Text("Practice Sessions")
                    Spacer()
                    Text("\(team.practiceSessions?.count ?? 0)")
                        .foregroundColor(.secondary)
                }

                HStack {
                    Text("Has Routine")
                    Spacer()
                    Text(team.routine != nil ? "Yes" : "No")
                        .foregroundColor(team.routine != nil ? AppConfiguration.Colors.success : .secondary)
                }
            }

            if let createdDate = team.createdDate {
                SwiftUI.Section("Created") {
                    HStack {
                        Text("Date Created")
                        Spacer()
                        Text(createdDate, style: .date)
                            .foregroundColor(.secondary)
                    }
                }
            }
        }
        .alert("Error", isPresented: .constant(errorMessage != nil)) {
            Button("OK") {
                errorMessage = nil
            }
        } message: {
            if let errorMessage = errorMessage {
                Text(errorMessage)
            }
        }
        .navigationTitle("Team Details")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") {
                    dismiss()
                }
            }

            ToolbarItem(placement: .confirmationAction) {
                Button("Save") {
                    if validate() {
                        Task {
                            await saveTeam()
                        }
                    }
                }
            }
        }
        .onAppear {
            loadTeamData()
        }
        .task {
            // Delay focus to allow view transition to complete
            try? await Task.sleep(nanoseconds: 500_000_000)  // 0.5 seconds
            isTextFieldFocused = true
        }
    }

    private func loadTeamData() {
        teamName = team.name ?? ""
        selectedLevel = Int(team.level)
        selectedTier = team.tier ?? ""
        selectedDivision = team.division ?? ""
        selectedSizeClass = team.sizeClass ?? ""
    }

    private func saveTeam() async {
        guard validate() else {
            return
        }

        isLoading = true
        errorMessage = nil

        team.name = teamName.trimmingCharacters(in: .whitespacesAndNewlines)
        team.level = Int16(selectedLevel)
        team.tier = selectedTier.isEmpty ? nil : selectedTier
        team.division = selectedDivision.isEmpty ? nil : selectedDivision
        team.sizeClass = selectedSizeClass.isEmpty ? nil : selectedSizeClass

        do {
            try viewContext.save()
            dismiss()
        } catch {
            // Handle save error if needed
            AppLogger.error("Failed to save team: \(error.localizedDescription)", category: .ui)
        }

        isLoading = false
    }
}

#if DEBUG
    #Preview {
        @MainActor
        func makePreview() -> some View {
            let controller = PersistenceController(inMemory: true)
            let context = controller.container.viewContext

            let team = Team(context: context)
            team.id = UUID()
            team.name = "Chaos"
            team.level = 1
            team.createdDate = Date()
            team.tier = "Elite"
            team.division = "Senior Open Coed"
            team.sizeClass = "Large (31–38)"

            _ = try? context.save()

            return TeamDetailsView(team: team)
                .environment(\.managedObjectContext, context)
        }
        return makePreview()
    }
#endif
