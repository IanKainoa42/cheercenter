// SwiftLint: If you see a warning about SwiftLint not installed, install it from https://github.com/realm/SwiftLint or remove the Run Script Phase.
import CoreData
import SwiftUI

struct EditStuntGroupView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var viewModel: EditStuntGroupViewModel
    @EnvironmentObject var stuntGroupViewModel: StuntGroupViewModel

    init(stuntGroup: StuntGroup, stuntGroupViewModel: StuntGroupViewModel) {
        _viewModel = StateObject(wrappedValue: EditStuntGroupViewModel(
            stuntGroup: stuntGroup,
            stuntGroupViewModel: stuntGroupViewModel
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
                    assignment: Binding<NSManagedObject?>(
                        get: {
                            guard let flyerId = viewModel.stuntGroupState.selectedFlyerId else { return nil }
                            return viewModel.athlete(for: flyerId)
                        },
                        set: { athlete in
                            viewModel.stuntGroupState.selectedFlyerId = athlete?.objectID
                        }
                    )
                )
                .padding()
                
                Spacer()
        }
        .padding()
        .navigationTitle(NSLocalizedString("Edit Stunt Group", comment: "Navigation title for editing stunt group"))
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: viewModel.shouldDismiss) { shouldDismiss in
            if shouldDismiss {
                dismiss()
            }
        }
        .alert("Attention", isPresented: $viewModel.isShowingAlert, presenting: viewModel.alertMessage) { _ in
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
    
    return EditStuntGroupView(stuntGroup: stuntGroup, stuntGroupViewModel: stuntGroupVM) // Pass stuntGroup and VM
        .environmentObject(stuntGroupVM)
}
