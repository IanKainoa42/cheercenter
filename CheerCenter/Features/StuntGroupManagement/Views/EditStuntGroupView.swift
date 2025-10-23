// SwiftLint: If you see a warning about SwiftLint not installed, install it from https://github.com/realm/SwiftLint or remove the Run Script Phase.
import CoreData
import SwiftUI

struct EditStuntGroupView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var viewModel: EditStuntGroupViewModel
    
    // Alert state
    @State private var alertMessage: String?
    @State private var isShowingAlert = false
    
    init(stuntGroup: StuntGroup, team: Team) {
        // This assumes StuntGroupViewModel is in the environment.
        let stuntGroupVM = StuntGroupViewModel()
        stuntGroupVM.setTeam(team)
        _viewModel = StateObject(wrappedValue: EditStuntGroupViewModel(
            stuntGroup: stuntGroup,
            stuntGroupViewModel: stuntGroupVM
        ))
    }
    
    var body: some View {
        VStack(spacing: 20) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(NSLocalizedString("Group Name: \(viewModel.stuntGroupState.groupName)", comment: "Group name display"))
                        .font(.headline)
                        .foregroundColor(.blue)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding()
                .background(Color.gray.opacity(0.1))
                .cornerRadius(10)
                
                StuntPositionPickersView(
                    athletes: viewModel.availableAthletes,
                    assignmentState: viewModel.stuntGroupState,
                    safeAthlete: viewModel.athlete(for:)
                )
                .padding()
                
                Spacer()
        }
        .padding()
        .navigationTitle(NSLocalizedString("Edit Stunt Group", comment: "Navigation title for editing stunt group"))
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: viewModel.viewState) { newState in
            handleViewStateChange(newState)
        }
        .alert("Attention", isPresented: $isShowingAlert, presenting: alertMessage) { message in
            Button(NSLocalizedString("OK", comment: "Button to dismiss alert")) {
                if case .saveError = viewModel.viewState {
                    viewModel.viewState = .idle
                }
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
                    if viewModel.viewState == .saving {
                        ProgressView().tint(.white)
                    } else {
                        Text("Save")
                    }
                }
                .disabled(!viewModel.isFormValid || viewModel.viewState == .saving)
            }
        }
    }
    
    private func handleViewStateChange(_ newState: StuntGroupFormViewState) {
        switch newState {
        case .validationError(let message), .saveError(let message), .dataIntegrityError(let message):
            self.alertMessage = message
            self.isShowingAlert = true
        case .idle, .saving:
            self.isShowingAlert = false
            self.alertMessage = nil
        }
    }
    
    private func saveStuntGroup() {
        Task {
            if await viewModel.saveChanges() {
                dismiss()
            }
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
    
    return EditStuntGroupView(stuntGroup: stuntGroup, team: team)
        .environmentObject(StuntGroupViewModel())
}
