import SwiftUI
import CoreData

struct AddTeamView: View {
    let existingTeam: Team?
    let onSave: () -> Void
    let onCancel: () -> Void
    
    @Environment(\.dismiss) private var dismiss
    @State private var teamName = ""
    @State private var selectedLevel = 1
    @State private var isLoading = false
    @State private var errorMessage: String?
    @Environment(\.managedObjectContext) private var viewContext
    @FocusState private var isTextFieldFocused: Bool
    
    let availableLevels = Array(1...7)
    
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
                Task {
                    await saveTeam()
                }
            }
        ) {
            SwiftUI.Section {
                TextField("Team Name", text: $teamName)
                    .textInputAutocapitalization(.words)
                    .autocorrectionDisabled()
                    .submitLabel(.done)
                    .focused($isTextFieldFocused)
                    .onSubmit {
                        if canSubmit {
                            Task {
                                await saveTeam()
                            }
                        }
                    }
            }
            
            SwiftUI.Section {
                Picker("Team Level", selection: $selectedLevel) {
                    ForEach(availableLevels, id: \.self) { level in
                        Text("Level \(level)").tag(level)
                    }
                }
                .pickerStyle(MenuPickerStyle())
            }
        }
        .onAppear {
            if let existing = existingTeam {
                teamName = existing.name ?? ""
                selectedLevel = Int(existing.level)
            } else {
                teamName = ""
                selectedLevel = 1
            }
            isTextFieldFocused = true
        }
    }
    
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
            } else {
                // Create new team
                let team = Team(context: viewContext)
                team.id = UUID()
                team.name = teamName.trimmingCharacters(in: .whitespacesAndNewlines)
                team.level = Int16(selectedLevel)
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
        errorMessage = nil
        isLoading = false
    }
}

// MARK: - Convenience Initializers

extension AddTeamView {
    static func addTeam(onSave: @escaping () -> Void = {}) -> AddTeamView {
        AddTeamView(
            existingTeam: nil,
            onSave: onSave,
            onCancel: {}
        )
    }
    
    static func editTeam(team: Team, onSave: @escaping () -> Void = {}) -> AddTeamView {
        AddTeamView(
            existingTeam: team,
            onSave: onSave,
            onCancel: {}
        )
    }
}

#Preview {
    AddTeamView.addTeam()
}
