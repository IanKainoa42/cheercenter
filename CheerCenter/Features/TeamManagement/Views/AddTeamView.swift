import CoreData
import SwiftUI

// MARK: - View
struct AddTeamView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    @FocusState private var isTextFieldFocused: Bool
    
    // Form state
    @State private var teamName = ""
    @State private var selectedLevel = 1
    @State private var selectedDivision: String?
    @State private var selectedAgeCategory: String?
    @State private var selectedTier: String?
    @State private var selectedAgeDivision: String?
    @State private var selectedSizeClass: String?
    @State private var errorMessage: String?
    
    // Centralize static data
    let availableLevels = Array(1...7)
    let availableDivisions = ["Elite Club", "Elite International", "Prep", "Novice", "CheerABILITIES", "Worlds"]
    let availableAgeCategories = ["Mini", "Youth", "Junior", "Senior", "International", "Open", "Other"]
    let availableTiers = ["Elite", "Premier", "Worlds", "Open", "Other"]
    let availableAgeDivisions = ["Tiny", "Mini", "Youth", "Youth Flex", "Junior", "Junior Flex", "Senior", "Senior Open", "Senior Open Coed", "U16", "U16 Coed", "U18", "U18 Coed", "International Open", "EA Novice", "EA Intermediate", "EA Elite", "Senior Coed", "U18 NT", "U18 Coed NT"]
    let availableSizeClasses = ["XSmall (5–16)", "Small (17–22)", "Medium (23–30)", "Large (31–38)"]

    var body: some View {
        ModalFormContainer(
            title: "Add New Team",
            primaryButtonTitle: "Save Team",
            primaryButtonDisabled: !canSubmit,
            leadingAction: {
                dismiss()
            },
            errorMessage: errorMessage,
            isProcessing: false,
            primaryAction: {
                saveTeam()
            }
        ) {
            SwiftUI.Section {
                TextField("Team Name", text: $teamName)
                    .autocorrectionDisabled()
                    .textFieldStyle(.roundedBorder)
                    .submitLabel(.done)
                    .focused($isTextFieldFocused)
                    .onSubmit { if canSubmit { saveTeam() } }
            }

            SwiftUI.Section("Competition Details") {
                Picker("Team Level", selection: $selectedLevel) {
                    ForEach(availableLevels, id: \.self) { level in
                        Text("Level \(level)").tag(level)
                    }
                }
                .pickerStyle(.menu)
                
                Picker("Division", selection: $selectedDivision) {
                    Text("Select Division").tag("")
                    ForEach(availableDivisions, id: \.self) { division in
                        Text(division).tag(division)
                    }
                }
                .pickerStyle(.menu)
                
                Picker("Age Category", selection: $selectedAgeCategory) {
                    Text("Select Age Category").tag("")
                    ForEach(availableAgeCategories, id: \.self) { category in
                        Text(category).tag(category)
                    }
                }
                .pickerStyle(.menu)
                
                Picker("Tier", selection: $selectedTier) {
                    Text("Select Tier").tag("")
                    ForEach(availableTiers, id: \.self) { tier in
                        Text(tier).tag(tier)
                    }
                }
                .pickerStyle(.menu)
                
                Picker("Age Division", selection: $selectedAgeDivision) {
                    Text("Select Age Division").tag("")
                    ForEach(availableAgeDivisions, id: \.self) { ageDivision in
                        Text(ageDivision).tag(ageDivision)
                    }
                }
                .pickerStyle(.menu)
                
                Picker("Size Class", selection: $selectedSizeClass) {
                    Text("Select Size Class").tag("")
                    ForEach(availableSizeClasses, id: \.self) { sizeClass in
                        Text(sizeClass).tag(sizeClass)
                    }
                }
                .pickerStyle(.menu)
            }
        }
        .onAppear {
            isTextFieldFocused = true
        }
    }
    
    // MARK: - Computed Properties
    
    private var canSubmit: Bool {
        !teamName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    
    // MARK: - Methods
    
    private func saveTeam() {
        do {
            let team = Team(context: viewContext)
            team.id = UUID()
            team.name = teamName.trimmingCharacters(in: .whitespacesAndNewlines)
            team.level = Int16(selectedLevel)
            team.createdDate = Date()
            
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
        return AddTeamView(onSave: onSave)
    }
    
    static func editTeam(team: Team, onSave: @escaping () -> Void = {}) -> AddTeamView {
        return AddTeamView(team: team, onSave: onSave)
    }
}

#Preview {
    AddTeamView.addTeam()
}
