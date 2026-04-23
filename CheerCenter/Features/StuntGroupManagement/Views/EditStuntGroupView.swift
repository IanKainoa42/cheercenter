// SwiftLint: If you see a warning about SwiftLint not installed, install it from https://github.com/realm/SwiftLint or remove the Run Script Phase.
import SwiftUI

struct EditStuntGroupView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var viewModel: EditStuntGroupViewModel
    @EnvironmentObject var stuntGroupViewModel: StuntGroupViewModel

    @State private var showingDeleteConfirmation = false

    // Optional environment value to detect if we are presented modally (approximate)
    @Environment(\.isPresented) var isPresented

    /// Directly observe the nested state so SwiftUI re-evaluates the button disabled state.
    @ObservedObject private var stuntGroupState: StuntGroupState

    init(stuntGroup: StuntGroup, stuntGroupViewModel: StuntGroupViewModel) {
        let vm = EditStuntGroupViewModel(
            stuntGroup: stuntGroup,
            stuntGroupViewModel: stuntGroupViewModel
        )
        _viewModel = StateObject(wrappedValue: vm)
        _stuntGroupState = ObservedObject(wrappedValue: vm.stuntGroupState)
    }

    var body: some View {
        FullStuntPositionPickersView(
            athletes: viewModel.availableAthletes,
            stuntGroupState: viewModel.stuntGroupState,
            isEditing: true,
            onDelete: { showingDeleteConfirmation = true }
        ) {
            SwiftUI.Section {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Changes are not saved automatically. Make sure to tap 'Save' when you are finished.")
                        .font(.footnote)
                        .foregroundColor(.secondary)

                    if let errorMessage = stuntGroupState.criticalValidationMessage {
                        Text(errorMessage)
                            .font(.footnote)
                            .foregroundColor(.red)
                            .accessibilityLabel("Error: \(errorMessage)")
                    }
                }
            }
            .listRowBackground(Color.clear)
            .listRowInsets(EdgeInsets())
            .padding(.horizontal)
            .padding(.top, 8)
        }
        .navigationTitle(
            viewModel.stuntGroupState.groupName.isEmpty
                ? NSLocalizedString("Edit Stunt Group", comment: "Navigation title for editing stunt group")
                : viewModel.stuntGroupState.groupName
        )
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: viewModel.shouldDismiss) { _, shouldDismiss in
            if shouldDismiss {
                dismiss()
            }
        }
        .alert(
            "Unable to Save", isPresented: $viewModel.isShowingAlert,
            presenting: viewModel.alertMessage
        ) { _ in
            Button(NSLocalizedString("OK", comment: "Button to dismiss alert")) {
                viewModel.isShowingAlert = false
            }
        } message: { message in
            Text(message)
        }
        .confirmationDialog(
            "Delete Stunt Group",
            isPresented: $showingDeleteConfirmation,
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive) {
                deleteStuntGroup()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Are you sure you want to delete this group? This action cannot be undone.")
        }
        .toolbar {
            // Only show Cancel if we suspect we are in a modal sheet where standard Back isn't available
            // Note: In strict NavigationStack push, we rely on the back button.
            // The usage of this view is migrating to Push, so Cancel is removed to prevent double-back confusion.
            // Callers presenting this modally should wrap in NavigationStack and can provide their own Close button if needed,
            // or rely on the swipe-down gesture.

            ToolbarItem(placement: .confirmationAction) {
                Button(action: saveStuntGroup) {
                    if viewModel.viewState.isLoading {
                        ProgressView().tint(AppConfiguration.Colors.background)
                    } else {
                        Text("Save")
                    }
                }
                .fontWeight(.bold)
                .disabled(!stuntGroupState.isFormValid || !viewModel.hasChanges || viewModel.viewState.isLoading)
            }
        }
    }

    private func saveStuntGroup() {
        Task {
            await viewModel.saveChanges()
        }
    }

    private func deleteStuntGroup() {
        Task {
            await viewModel.deleteGroup()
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

    return NavigationStack {
        EditStuntGroupView(stuntGroup: stuntGroup, stuntGroupViewModel: stuntGroupVM)
            .environmentObject(stuntGroupVM)
    }
}
