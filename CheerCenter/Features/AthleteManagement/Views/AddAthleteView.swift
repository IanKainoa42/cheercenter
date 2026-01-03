import CoreData
import SwiftUI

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

    init(
        team: Team, existingAthlete: Athlete? = nil, onSave: @escaping () -> Void = {},
        onCancel: @escaping () -> Void = {}
    ) {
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
            SwiftUI.Section(footer: Text("Enter the athlete's full name")) {
                HStack {
                    TextField("Athlete Name", text: $athleteName)
                        .textContentType(.name)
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

                    if !athleteName.isEmpty {
                        Button {
                            athleteName = ""
                        } label: {
                            Image(systemName: "multiply.circle.fill")
                                .foregroundColor(.secondary)
                        }
                        .accessibilityLabel("Clear name")
                        .buttonStyle(.plain)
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
        }
        .task {
            // Delay focus to allow view transition to complete and avoid keyboard hanging
            try? await Task.sleep(nanoseconds: 500_000_000) // 0.5 seconds
            isTextFieldFocused = true
        }
    }

    private func saveAthlete() async {
        let trimmedName = athleteName.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !trimmedName.isEmpty else {
            errorMessage = "Please enter an athlete name"
            return
        }

        // Check for duplicates
        let athletes = team.athletes?.allObjects as? [Athlete] ?? []
        let isDuplicate = athletes.contains { athlete in
            // Skip the current athlete if editing
            if let existing = existingAthlete, existing.objectID == athlete.objectID {
                return false
            }
            return (athlete.name ?? "").caseInsensitiveCompare(trimmedName) == .orderedSame
        }

        if isDuplicate {
            errorMessage = "An athlete with this name already exists on the team."
            return
        }

        isLoading = true
        errorMessage = nil

        // Perform updates
        if let existing = existingAthlete {
            // Update existing athlete
            existing.name = trimmedName
        } else {
            // Create new athlete
            let athlete = Athlete(context: viewContext)
            athlete.id = UUID()
            athlete.name = trimmedName
            athlete.team = team
        }

        // Save context
        do {
            try viewContext.save()
            resetForm()
            onSave()
            dismiss()
        } catch {
            AppLogger.error("Error saving athlete: \(error.localizedDescription)", category: .ui)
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
            existingAthlete: nil as Athlete?,
            onSave: onSave
        ) {}
    }

    static func editAthlete(team: Team, athlete: Athlete, onSave: @escaping () -> Void = {})
        -> AddAthleteView
    {
        AddAthleteView(
            team: team,
            existingAthlete: athlete,
            onSave: onSave
        ) {}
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
