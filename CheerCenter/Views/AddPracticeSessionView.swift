import SwiftUI
import CoreData

struct AddPracticeSessionView: View {
    let team: Team
    @EnvironmentObject var viewModel: PracticeSessionViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext

    private var saveDisabled: Bool {
        viewModel.isLoading
    }

    var body: some View {
        NavigationStack {
            Form(content: {
                DatePicker("Run Through Date", selection: $viewModel.sessionDate, displayedComponents: [.date, .hourAndMinute])

                TextField("Focus", text: $viewModel.focus)
                    .textInputAutocapitalization(.sentences)

                SwiftUI.Section("Notes") {
                    TextEditor(text: $viewModel.notes)
                        .frame(minHeight: 120)
                }

                if let errorMessage = viewModel.errorMessage {
                    SwiftUI.Section {
                        Text(errorMessage)
                            .foregroundColor(.red)
                            .font(.footnote)
                    }
                }
            })
            .navigationTitle("New Run Through")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        viewModel.resetForm()
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        Task {
                            await viewModel.createSession(for: team, context: viewContext)
                            if viewModel.errorMessage == nil {
                                dismiss()
                            }
                        }
                    }
                    .disabled(saveDisabled)
                }
            }
        }
    }
}
