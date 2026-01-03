// SwiftLint: If you see a warning about SwiftLint not installed, install it from https://github.com/realm/SwiftLint or remove the Run Script Phase.
import SwiftUI

struct EditStuntGroupView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var viewModel: EditStuntGroupViewModel
    @EnvironmentObject var stuntGroupViewModel: StuntGroupViewModel

    init(stuntGroup: StuntGroup, stuntGroupViewModel: StuntGroupViewModel) {
        _viewModel = StateObject(
            wrappedValue: EditStuntGroupViewModel(
                stuntGroup: stuntGroup,
                stuntGroupViewModel: stuntGroupViewModel
            ))
    }
    var body: some View {
        NavigationStack {
            FullStuntPositionPickersView(
                athletes: viewModel.availableAthletes,
                stuntGroupState: viewModel.stuntGroupState,
                groupName: viewModel.stuntGroupState.groupName
            )
            .navigationTitle(
                NSLocalizedString(
                    "Edit Stunt Group", comment: "Navigation title for editing stunt group")
            )
            .navigationBarTitleDisplayMode(.inline)
            .onChange(of: viewModel.shouldDismiss) { _, shouldDismiss in
                if shouldDismiss {
                    dismiss()
                }
            }
            .alert(
                "Attention", isPresented: $viewModel.isShowingAlert,
                presenting: viewModel.alertMessage
            ) { _ in
                Button(NSLocalizedString("OK", comment: "Button to dismiss alert")) {
                    viewModel.isShowingAlert = false
                }
            } message: { message in
                Text(message)
            }
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(NSLocalizedString("Cancel", comment: "Cancel button")) {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: saveStuntGroup) {
                        if viewModel.viewState.isLoading {
                            ProgressView().tint(.white)
                        } else {
                            Text("Save")
                        }
                    }
                    .disabled(!viewModel.isFormValid || viewModel.viewState.isLoading)
                }
            }
        }
    }

    private func saveStuntGroup() {
        Task {
            await viewModel.saveChanges()
        }
    }
}

#Preview {
    let context = PersistenceController.shared.container.viewContext
    let team = Team(context: context)
    team.id = UUID()
    team.name = NSLocalizedString("Sample Team", comment: "Sample team name for preview")
    team.createdDate = Date()

    let stuntGroup = StuntGroup(context: context)
    stuntGroup.id = UUID()
    stuntGroup.name = "Group 1"
    stuntGroup.createdDate = Date()
    stuntGroup.team = team

    let stuntGroupVM = StuntGroupViewModel()
    stuntGroupVM.setTeam(team)

    return EditStuntGroupView(stuntGroup: stuntGroup, stuntGroupViewModel: stuntGroupVM)  // Pass stuntGroup and VM
        .environmentObject(stuntGroupVM)
}
