import SwiftUI
import CoreData

struct AddAthleteView: View {
    let team: Team
    let existingAthlete: Athlete?
    let onSave: () -> Void
    let onCancel: () -> Void
    
    @Environment(\.dismiss) private var dismiss
    @State private var athleteName = ""
    @State private var isLoading = false
    @State private var errorMessage: String?
    @Environment(\.managedObjectContext) private var viewContext
    @FocusState private var isTextFieldFocused: Bool
    
    var canSubmit: Bool {
        !athleteName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !isLoading
    }
    
    var title: String {
        existingAthlete == nil ? "New Athlete" : "Edit Athlete"
    }
    
    init(team: Team, existingAthlete: Athlete? = nil, onSave: @escaping () -> Void = {}, onCancel: @escaping () -> Void = {}) {
        self.team = team
        self.existingAthlete = existingAthlete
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
                    await saveAthlete()
                }
            }
        ) {
            SwiftUI.Section {
                TextField("Athlete Name", text: $athleteName)
                    .textInputAutocapitalization(.words)
                    .autocorrectionDisabled()
                    .submitLabel(.done)
                    .focused($isTextFieldFocused)
                    .onSubmit {
                        if canSubmit {
                            Task {
                                await saveAthlete()
                            }
                        }
                    }
            }
        }
        .onAppear {
            if let existing = existingAthlete {
                athleteName = existing.name ?? ""
            } else {
                athleteName = ""
            }
            isTextFieldFocused = true
        }
    }
    
    private func saveAthlete() async {
        guard canSubmit else {
            errorMessage = "Please enter an athlete name"
            return
        }
        
        isLoading = true
        errorMessage = nil
        
        do {
            if let existing = existingAthlete {
                // Update existing athlete
                existing.name = athleteName.trimmingCharacters(in: .whitespacesAndNewlines)
            } else {
                // Create new athlete
                let athlete = Athlete(context: viewContext)
                athlete.id = UUID()
                athlete.name = athleteName.trimmingCharacters(in: .whitespacesAndNewlines)
                athlete.team = team
            }
            
            try viewContext.save()
            resetForm()
            onSave()
            dismiss()
        } catch {
            errorMessage = "Failed to save athlete: \(error.localizedDescription)"
        }
        
        isLoading = false
    }
    
    private func resetForm() {
        athleteName = ""
        errorMessage = nil
        isLoading = false
    }
}

// MARK: - Convenience Initializers

extension AddAthleteView {
    static func addAthlete(team: Team, onSave: @escaping () -> Void = {}) -> AddAthleteView {
        AddAthleteView(
            team: team,
            existingAthlete: nil,
            onSave: onSave,
            onCancel: {}
        )
    }
    
    static func editAthlete(team: Team, athlete: Athlete, onSave: @escaping () -> Void = {}) -> AddAthleteView {
        AddAthleteView(
            team: team,
            existingAthlete: athlete,
            onSave: onSave,
            onCancel: {}
        )
    }
}

#Preview {
    let context = PersistenceController.shared.container.viewContext
    let team = Team(context: context)
    team.id = UUID()
    team.name = "Sample Team"
    team.createdDate = Date()
    return AddAthleteView.addAthlete(team: team)
}
