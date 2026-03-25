import CoreData
import SwiftUI

// MARK: - View
struct AddTeamView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    @FocusState private var isTextFieldFocused: Bool
    
    // Team being edited (nil when creating new team)
    private let teamToEdit: Team?
    
    // Form state
    @State private var teamName = ""
    @State private var selectedLevel = 1
    @State private var selectedDivision: String = "" // This will now use age division options
    @State private var selectedTier: String = ""
    @State private var selectedSizeClass: String = ""
    @State private var configuredAthleteCount = 0
    @State private var errorMessage: String?
    @State private var showValidationError = false
    @State private var hasLoadedData = false
    
    // Centralize static data
    let availableLevels = Array(1...7)
    let availableDivisions = ["Tiny", "Mini", "Youth", "Youth Flex", "Junior", "Junior Flex", "Senior", "Senior Open", "Senior Open Coed", "U16", "U16 Coed", "U18", "U18 Coed", "International Open", "EA Novice", "EA Intermediate", "EA Elite", "Senior Coed", "U18 NT", "U18 Coed NT"]
    let availableTiers = ["Elite", "Premier", "Worlds", "Open", "Other"]
    let availableSizeClasses = ["XSmall (5–16)", "Small (17–22)", "Medium (23–30)", "Large (31–38)"]
    
    // Private initializer
    private init(teamToEdit: Team? = nil) {
        self.teamToEdit = teamToEdit
    }

    var body: some View {
        ModalFormContainer(
            title: teamToEdit == nil ? "Add New Team" : "Edit Team",
            primaryButtonTitle: teamToEdit == nil ? "Create Team" : "Update Team",
            primaryButtonDisabled: !canSubmit,
            leadingAction: {
                dismiss()
            },
            errorMessage: errorMessage,
            isProcessing: false,
            primaryAction: {
                if validate() {
                    saveTeam()
                }
            }
        ) {
            SwiftUI.Section(footer: Text("Official team name as registered for competitions")) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Team Name *")
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundColor(.secondary)

                    HStack {
                        TextField("Team Name", text: $teamName)
                            .autocorrectionDisabled()
                            .submitLabel(.done)
                            .focused($isTextFieldFocused)
                            .onChange(of: teamName) { _, _ in
                                if showValidationError {
                                    showValidationError = false
                                }
                            }
                            .onSubmit {
                                if validate() {
                                    saveTeam()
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

                    if showValidationError {
                        Text(teamName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Team name is required" : (errorMessage ?? "Invalid team name"))
                            .font(.caption)
                            .foregroundColor(AppConfiguration.Colors.error)
                    }
                }
            }

            SwiftUI.Section("Competition Details") {
                Picker("Team Level", selection: $selectedLevel) {
                    ForEach(availableLevels, id: \.self) { level in
                        Text("Level \(level)").tag(level)
                    }
                }
                .pickerStyle(.menu)
                
                Picker("Tier", selection: $selectedTier) {
                    Text("Unassigned").tag("")
                    ForEach(availableTiers, id: \.self) { tier in
                        Text(tier).tag(tier)
                    }
                }
                .pickerStyle(.menu)
                
                Picker("Division", selection: $selectedDivision) {
                    Text("Unassigned").tag("")
                    ForEach(availableDivisions, id: \.self) { division in
                        Text(division).tag(division)
                    }
                }
                .pickerStyle(.menu)
                
                Picker("Size Class", selection: $selectedSizeClass) {
                    Text("Unassigned").tag("")
                    ForEach(availableSizeClasses, id: \.self) { sizeClass in
                        Text(sizeClass).tag(sizeClass)
                    }
                }
                .pickerStyle(.menu)
            }

            SwiftUI.Section(
                footer: Text(
                    "Set a general team size for scoring when you do not want to create every athlete profile yet."
                )
            ) {
                Stepper(value: $configuredAthleteCount, in: 0...40) {
                    HStack {
                        Text("Team Size")
                        Spacer()
                        Text(configuredAthleteCount == 0 ? "Use roster only" : "\(configuredAthleteCount) athletes")
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .onAppear {
            if !hasLoadedData {
                loadTeamData()
                hasLoadedData = true
            }
        }
        .task {
            // Delay focus to allow view transition to complete
            try? await Task.sleep(nanoseconds: 100_000_000) // 0.1 seconds
            isTextFieldFocused = true
        }
    }
    
    // MARK: - Computed Properties
    
    private var canSubmit: Bool {
        guard ValidationUtils.validateNotEmpty(teamName, fieldName: "Team name") == nil else { return false }
        let trimmed = teamName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !teamName.localizedCaseInsensitiveContains("Seeded Team") else { return false }
        guard !looksLikeTimestamp(trimmed) else { return false }
        return true
    }
    
    // MARK: - Methods

    private func validate() -> Bool {
        let trimmedName = teamName.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmedName.isEmpty {
            showValidationError = true
            errorMessage = nil // ModalFormContainer handles the general error, we show inline
            return false
        }

        if teamName.localizedCaseInsensitiveContains("Seeded Team") {
            showValidationError = true
            errorMessage = "Please enter your team's actual name."
            return false
        }

        if looksLikeTimestamp(trimmedName) {
            showValidationError = true
            errorMessage = "Please enter a real team name instead of an auto-generated one."
            return false
        }

        showValidationError = false
        errorMessage = nil
        return true
    }

    /// Detects auto-generated timestamp-style names like "Team Jan 18, 2026 at 7:36 PM"
    private func looksLikeTimestamp(_ name: String) -> Bool {
        // Match common date patterns: "Mon DD, YYYY", "MM/DD/YYYY", "YYYY-MM-DD"
        let datePatterns = [
            "\\b(Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec)\\s+\\d{1,2},?\\s+\\d{4}\\b",
            "\\b\\d{1,2}/\\d{1,2}/\\d{2,4}\\b",
            "\\b\\d{4}-\\d{2}-\\d{2}\\b",
            "\\b\\d{1,2}:\\d{2}\\s*(AM|PM|am|pm)\\b"
        ]
        for pattern in datePatterns {
            if name.range(of: pattern, options: .regularExpression) != nil {
                return true
            }
        }
        return false
    }
    
    private func loadTeamData() {
        guard let team = teamToEdit else { return }
        
        teamName = team.name ?? ""
        selectedLevel = Int(team.level)
        selectedTier = team.tier ?? ""
        selectedDivision = team.division ?? ""
        selectedSizeClass = team.sizeClass ?? ""
        configuredAthleteCount = team.plannedAthleteCount
    }
    
    private func saveTeam() {
        guard validate() else { return }
        do {
            if let team = teamToEdit {
                // Update existing team
                let teamInContext: Team
                if team.managedObjectContext == viewContext {
                    // Team is already in the current context
                    teamInContext = team
                } else {
                    // Team is from a different context, fetch it
                    guard let fetchedTeam = try? viewContext.existingObject(with: team.objectID) as? Team else {
                        errorMessage = "Team not found in context"
                        return
                    }
                    teamInContext = fetchedTeam
                }
                
                teamInContext.name = teamName.trimmingCharacters(in: .whitespacesAndNewlines)
                teamInContext.level = Int16(selectedLevel)
                teamInContext.tier = selectedTier.isEmpty ? nil : selectedTier
                teamInContext.division = selectedDivision.isEmpty ? nil : selectedDivision
                teamInContext.sizeClass = selectedSizeClass.isEmpty ? nil : selectedSizeClass
                teamInContext.configuredAthleteCount = Int16(configuredAthleteCount)
            } else {
                // Create new team
                let team = Team(context: viewContext)
                team.id = UUID()
                team.name = teamName.trimmingCharacters(in: .whitespacesAndNewlines)
                team.level = Int16(selectedLevel)
                team.tier = selectedTier.isEmpty ? nil : selectedTier
                team.division = selectedDivision.isEmpty ? nil : selectedDivision
                team.sizeClass = selectedSizeClass.isEmpty ? nil : selectedSizeClass
                team.configuredAthleteCount = Int16(configuredAthleteCount)
                team.createdDate = Date()
                
                // Automatically create routine with Section 1
                let routine = Routine(context: viewContext)
                routine.id = UUID()
                routine.createdDate = Date()
                routine.team = team
                
                let section1 = Section(context: viewContext)
                section1.id = UUID()
                section1.name = "Section 1"
                section1.order = 1
                section1.routine = routine
            }
            
            try viewContext.save()
            dismiss()
        } catch {
            errorMessage = "Failed to save team: \(error.localizedDescription)"
        }
    }
}

// MARK: - Convenience Initializers
extension AddTeamView {
    static func addTeam(onSave: @escaping () -> Void = {}) -> AddTeamView {
        AddTeamView(teamToEdit: nil)
    }
    
    static func editTeam(team: Team, onSave: @escaping () -> Void = {}) -> AddTeamView {
        AddTeamView(teamToEdit: team)
    }
}

#if DEBUG
#Preview {
    let controller = PersistenceController(inMemory: true)
    AddTeamView.addTeam()
        .environment(\.managedObjectContext, controller.container.viewContext)
}
#endif
