import SwiftUI
import CoreData


// MARK: - View
struct AddTeamView: View {
    let existingTeam: Team?
    let onSave: () -> Void
    let onCancel: () -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    @FocusState private var isTextFieldFocused: Bool

    @State private var teamName = ""
    @State private var selectedLevel = 1
    @State private var selectedDivision = ""
    @State private var selectedAgeCategory = ""
    @State private var selectedTier = ""
    @State private var selectedAgeDivision = ""
    @State private var selectedSizeClass = ""
    @State private var isLoading = false
    @State private var errorMessage: String?

    let availableLevels = Array(1...7)
    let availableDivisions = ["Elite Club", "Elite International", "Prep", "Novice", "CheerABILITIES", "Worlds"]
    let availableAgeCategories = ["Mini", "Youth", "Junior", "Senior", "International", "Open", "Other"]
    let availableTiers = ["Elite", "Premier", "Worlds", "Open", "Other"]
    let availableAgeDivisions = ["Tiny", "Mini", "Youth", "Youth Flex", "Junior", "Junior Flex", "Senior", "Senior Open", "Senior Open Coed", "U16", "U16 Coed", "U18", "U18 Coed", "International Open", "EA Novice", "EA Intermediate", "EA Elite", "Senior Coed", "U18 NT", "U18 Coed NT"]
    let availableSizeClasses = ["Small (5–22)", "Medium (23–30)", "Large (31–38)", "XSmall (5–16)", "Small (17–22)", "Medium (23–30)", "Large (31–38)", "Small (16–24)", "Medium (25–30)"]

    var canSubmit: Bool {
        !teamName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !isLoading
    }

    var title: String {
        existingTeam == nil ? "New Team" : "Edit Team"
    }

    init(existingTeam: Team? = nil, onSave: @escaping () -> Void = {}, onCancel: @escaping () -> Void = {}) {
        self.existingTeam = existingTeam
        self.onSave = onSave
        self.onCancel = onCancel
    }

    var body: some View {
        ModalFormContainer(
            title: title,
            primaryButtonTitle: "Save",
            primaryButtonDisabled: !canSubmit,
            leadingAction: {
                resetForm()
                onCancel()
                dismiss()
            },
            errorMessage: errorMessage,
            isProcessing: isLoading,
            primaryAction: {
                Task { await saveTeam() }
            }
        ) {
            SwiftUI.Section {
                TextField("Team Name", text: $teamName)
                    .textInputAutocapitalization(.words)
                    .autocorrectionDisabled()
                    .submitLabel(.done)
                    .focused($isTextFieldFocused)
                    .onSubmit { if canSubmit { Task { await saveTeam() } } }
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
            if let existing = existingTeam {
                teamName = existing.name ?? ""
                selectedLevel = Int(existing.level)
                selectedDivision = existing.division ?? ""
                selectedAgeCategory = existing.ageCategory ?? ""
                selectedTier = existing.tier ?? ""
                selectedAgeDivision = existing.ageDivision ?? ""
                selectedSizeClass = existing.sizeClass ?? ""
            } else {
                teamName = ""
                selectedLevel = 1
                selectedDivision = ""
                selectedAgeCategory = ""
                selectedTier = ""
                selectedAgeDivision = ""
                selectedSizeClass = ""
            }
            isTextFieldFocused = true
        }
    }

    // MARK: - Actions
    private func saveTeam() async {
        guard canSubmit else {
            errorMessage = "Please enter a team name"
            return
        }
        
        isLoading = true
        errorMessage = nil
        
        do {
            if let existing = existingTeam {
                // Update existing team
                existing.name = teamName.trimmingCharacters(in: .whitespacesAndNewlines)
                existing.level = Int16(selectedLevel)
                existing.division = selectedDivision.isEmpty ? nil : selectedDivision
                existing.ageCategory = selectedAgeCategory.isEmpty ? nil : selectedAgeCategory
                existing.tier = selectedTier.isEmpty ? nil : selectedTier
                existing.ageDivision = selectedAgeDivision.isEmpty ? nil : selectedAgeDivision
                existing.sizeClass = selectedSizeClass.isEmpty ? nil : selectedSizeClass
            } else {
                // Create new team
                let team = Team(context: viewContext)
                team.id = UUID()
                team.name = teamName.trimmingCharacters(in: .whitespacesAndNewlines)
                team.level = Int16(selectedLevel)
                team.division = selectedDivision.isEmpty ? nil : selectedDivision
                team.ageCategory = selectedAgeCategory.isEmpty ? nil : selectedAgeCategory
                team.tier = selectedTier.isEmpty ? nil : selectedTier
                team.ageDivision = selectedAgeDivision.isEmpty ? nil : selectedAgeDivision
                team.sizeClass = selectedSizeClass.isEmpty ? nil : selectedSizeClass
                team.createdDate = Date()
            }
            
            try viewContext.save()
            resetForm()
            onSave()
            dismiss()
        } catch {
            errorMessage = "Failed to save team: \(error.localizedDescription)"
        }
        
        isLoading = false
    }

    private func resetForm() {
        teamName = ""
        selectedLevel = 1
        selectedDivision = ""
        selectedAgeCategory = ""
        selectedTier = ""
        selectedAgeDivision = ""
        selectedSizeClass = ""
        errorMessage = nil
        isLoading = false
    }
}

// MARK: - Convenience Initializers
extension AddTeamView {
    static func addTeam(onSave: @escaping () -> Void = {}) -> AddTeamView {
        AddTeamView(existingTeam: nil, onSave: onSave, onCancel: {})
    }
    static func editTeam(team: Team, onSave: @escaping () -> Void = {}) -> AddTeamView {
        AddTeamView(existingTeam: team, onSave: onSave, onCancel: {})
    }
}

#Preview { AddTeamView.addTeam() }