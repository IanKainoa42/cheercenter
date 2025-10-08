import SwiftUI
import CoreData

struct AddStuntGroupView: View {
    let team: Team
    @EnvironmentObject var stuntGroupViewModel: StuntGroupViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    
    // Real-time athletes data using @FetchRequest
    @FetchRequest private var athletesFetch: FetchedResults<Athlete>
    
    // Computed property to convert FetchedResults to Array
    private var athletes: [Athlete] {
        Array(athletesFetch)
    }
    
    // State for position assignments using NSManagedObjectID for consistency
    @State private var selectedFlyerId: NSManagedObjectID?
    @State private var selectedSpotterId: NSManagedObjectID?
    @State private var selectedMainBaseId: NSManagedObjectID?
    @State private var selectedSideBaseId: NSManagedObjectID?
    @State private var selectedFrontSpotId: NSManagedObjectID?
    @State private var groupName = "Select a Flyer"
    
    // Save operation state
    @State private var isSaving = false
    @State private var saveError: String?
    @State private var showSaveError = false
    @State private var showValidationError = false
    @State private var validationMessage = ""
    
    init(team: Team) {
        self.team = team
        
        // Initialize @FetchRequest for athletes filtered by team
        self._athletesFetch = FetchRequest<Athlete>(
            sortDescriptors: [NSSortDescriptor(keyPath: \Athlete.name, ascending: true)],
            predicate: NSPredicate(format: "team == %@", team)
        )
    }
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Header
                headerView
                
                // Position Assignment Section
                ScrollView {
                    VStack(spacing: 20) {
                        Text("Assign Athletes to Stunt Positions")
                            .font(.headline)
                            .padding(.top)
                        
                        // Position Cards
                        VStack(spacing: 16) {
                            // Required Positions
                            Text("Required Positions")
                                .font(.subheadline)
                                .fontWeight(.semibold)
                                .foregroundColor(.secondary)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            
                            positionCard(
                                title: "Flyer",
                                subtitle: "Required",
                                icon: "person.fill",
                                color: .blue,
                                selectedId: $selectedFlyerId,
                                isRequired: true
                            )
                            
                            positionCard(
                                title: "Spotter/Backspot",
                                subtitle: "Required",
                                icon: "person.fill",
                                color: .green,
                                selectedId: $selectedSpotterId,
                                isRequired: true
                            )
                            
                            positionCard(
                                title: "Main Base",
                                subtitle: "Required",
                                icon: "person.fill",
                                color: .orange,
                                selectedId: $selectedMainBaseId,
                                isRequired: true
                            )
                            
                            // Optional Positions
                            Text("Optional Positions")
                                .font(.subheadline)
                                .fontWeight(.semibold)
                                .foregroundColor(.secondary)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.top, 8)
                            
                            positionCard(
                                title: "Side Base",
                                subtitle: "Optional",
                                icon: "person.fill",
                                color: .purple,
                                selectedId: $selectedSideBaseId,
                                isRequired: false
                            )
                            
                            positionCard(
                                title: "Front Spot",
                                subtitle: "Optional",
                                icon: "person.fill",
                                color: .red,
                                selectedId: $selectedFrontSpotId,
                                isRequired: false
                            )
                        }
                        
                        // Assignment Summary
                        if hasAnyAssignments {
                            assignmentSummaryView
                        }
                        
                        // Validation Requirements
                        validationRequirementsView
                        
                        // Validation Error Banner
                        if !isFormValid && hasAnyAssignments {
                            validationErrorBanner
                        }
                    }
                    .padding()
                }
                
                // Action Buttons
                actionButtonsView
            }
            .navigationTitle("Add Stunt Group")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
        }
        .alert("Save Error", isPresented: $showSaveError) {
            Button("OK") {
                showSaveError = false
                saveError = nil
            }
        } message: {
            Text(saveError ?? "An unknown error occurred while saving.")
        }
        .alert("Validation Error", isPresented: $showValidationError) {
            Button("OK") {
                showValidationError = false
                validationMessage = ""
            }
        } message: {
            Text(validationMessage)
        }
    }
    
    // MARK: - View Components
    
    private var headerView: some View {
        VStack(spacing: 8) {
            Text("Create New Stunt Group")
                .font(.title2)
                .fontWeight(.bold)
            
            Text("Assign athletes to stunt positions")
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .padding()
        .background(Color(.systemGray6))
    }
    
    private func positionCard(
        title: String,
        subtitle: String,
        icon: String,
        color: Color,
        selectedId: Binding<NSManagedObjectID?>,
        isRequired: Bool
    ) -> some View {
        VStack(spacing: 12) {
            HStack {
                Image(systemName: icon)
                    .foregroundColor(color)
                    .font(.title2)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.headline)
                        .foregroundColor(.primary)
                    
                    Text(subtitle)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                if selectedId.wrappedValue != nil {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.green)
                        .font(.title2)
                }
            }
            
            // Athlete Picker
            Picker("Select \(title)", selection: selectedId) {
                Text("None Selected")
                    .tag(nil as NSManagedObjectID?)
                
                ForEach(availableAthletes(for: selectedId), id: \.objectID) { athlete in
                    Text(AthleteNameFormatter.shortName(for: athlete))
                        .tag(athlete.objectID as NSManagedObjectID?)
                }
            }
            .pickerStyle(.menu)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(Color(.systemGray6))
            .cornerRadius(8)
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(.systemBackground))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(isRequired ? color.opacity(0.3) : Color.gray.opacity(0.2), lineWidth: 1)
                )
        )
    }
    
    private var assignmentSummaryView: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Assignment Summary")
                .font(.headline)
                .foregroundColor(.primary)
            
            VStack(alignment: .leading, spacing: 8) {
                if let athlete = athlete(for: selectedFlyerId) {
                    summaryRow(position: "Flyer", athlete: athlete, color: .blue)
                }
                if let athlete = athlete(for: selectedSpotterId) {
                    summaryRow(position: "Spotter", athlete: athlete, color: .green)
                }
                if let athlete = athlete(for: selectedMainBaseId) {
                    summaryRow(position: "Main Base", athlete: athlete, color: .orange)
                }
                if let athlete = athlete(for: selectedSideBaseId) {
                    summaryRow(position: "Side Base", athlete: athlete, color: .purple)
                }
                if let athlete = athlete(for: selectedFrontSpotId) {
                    summaryRow(position: "Front Spot", athlete: athlete, color: .red)
                }
            }
        }
        .padding()
        .background(Color.blue.opacity(0.1))
        .cornerRadius(12)
    }
    
    private func summaryRow(position: String, athlete: Athlete, color: Color) -> some View {
        HStack {
            Circle()
                .fill(color)
                .frame(width: 8, height: 8)
            Text("\(position): \(AthleteNameFormatter.shortName(for: athlete))")
                .font(.body)
            Spacer()
        }
    }
    
    private var validationRequirementsView: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Requirements")
                .font(.headline)
                .foregroundColor(.primary)
            
            VStack(alignment: .leading, spacing: 4) {
                requirementRow(text: "✓ Flyer (required)", isMet: selectedFlyerId != nil)
                requirementRow(text: "✓ Spotter/Backspot (required)", isMet: selectedSpotterId != nil)
                requirementRow(text: "✓ At least 1 Base (required)", isMet: selectedMainBaseId != nil || selectedSideBaseId != nil)
                requirementRow(text: "✓ Maximum 2 Bases", isMet: true) // Always true since we only have 2 base positions
                requirementRow(text: "✓ Maximum 1 Front Spot", isMet: true) // Always true since we only have 1 front spot position
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
    
    private var validationErrorBanner: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundColor(.orange)
                Text("Missing Required Positions")
                    .font(.headline)
                    .foregroundColor(.primary)
            }
            
            VStack(alignment: .leading, spacing: 4) {
                if selectedFlyerId == nil {
                    missingRequirementRow(text: "Flyer is required")
                }
                if selectedSpotterId == nil {
                    missingRequirementRow(text: "Spotter/Backspot is required")
                }
                if selectedMainBaseId == nil && selectedSideBaseId == nil {
                    missingRequirementRow(text: "At least one base is required")
                }
            }
        }
        .padding()
        .background(Color.orange.opacity(0.1))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.orange.opacity(0.3), lineWidth: 1)
        )
        .cornerRadius(12)
    }
    
    private func missingRequirementRow(text: String) -> some View {
        HStack {
            Image(systemName: "xmark.circle.fill")
                .foregroundColor(.orange)
            Text(text)
                .font(.caption)
                .foregroundColor(.primary)
            Spacer()
        }
    }
    
    private func requirementRow(text: String, isMet: Bool) -> some View {
        HStack {
            Image(systemName: isMet ? "checkmark.circle.fill" : "circle")
                .foregroundColor(isMet ? .green : .gray)
            Text(text)
                .font(.caption)
                .foregroundColor(isMet ? .primary : .secondary)
            Spacer()
        }
    }
    
    private var actionButtonsView: some View {
        HStack(spacing: 16) {
            Button("Clear All") {
                clearAllSelections()
            }
            .buttonStyle(.bordered)
            .disabled(!hasAnyAssignments)
            
            Button("Create Stunt Group") {
                createStuntGroup()
            }
            .buttonStyle(.borderedProminent)
            .disabled(!isFormValid || isSaving)
            .overlay(
                Group {
                    if isSaving {
                        ProgressView()
                            .scaleEffect(0.8)
                    }
                }
            )
            .help(isFormValid ? "Create stunt group" : "Select flyer, spotter, and at least one base")
        }
        .padding()
        .background(Color(.systemBackground))
        .overlay(
            Rectangle()
                .frame(height: 1)
                .foregroundColor(Color(.separator)),
            alignment: .top
        )
    }
    
    // MARK: - Helper Methods
    
    private func athlete(for id: NSManagedObjectID?) -> Athlete? {
        guard let id = id else { return nil }
        return athletes.first { $0.objectID == id }
    }
    
    private func availableAthletes(for selectedId: Binding<NSManagedObjectID?>) -> [Athlete] {
        let currentSelection = selectedId.wrappedValue
        return athletes.filter { athlete in
            // Include the currently selected athlete
            if athlete.objectID == currentSelection {
                return true
            }
            // Exclude athletes already selected in other positions
            return !isAthleteSelectedInOtherPosition(athlete.objectID, excluding: selectedId)
        }
    }
    
    private func isAthleteSelectedInOtherPosition(_ athleteId: NSManagedObjectID, excluding: Binding<NSManagedObjectID?>) -> Bool {
        let otherSelections = [
            selectedFlyerId,
            selectedSpotterId,
            selectedMainBaseId,
            selectedSideBaseId,
            selectedFrontSpotId
        ].filter { $0 != excluding.wrappedValue }
        
        return otherSelections.contains(athleteId)
    }
    
    private var hasAnyAssignments: Bool {
        selectedFlyerId != nil ||
        selectedSpotterId != nil ||
        selectedMainBaseId != nil ||
        selectedSideBaseId != nil ||
        selectedFrontSpotId != nil
    }
    
    private var isFormValid: Bool {
        // Check minimum requirements
        let hasFlyer = selectedFlyerId != nil
        let hasSpotter = selectedSpotterId != nil
        let hasAtLeastOneBase = selectedMainBaseId != nil || selectedSideBaseId != nil
        
        let isValid = hasFlyer && hasSpotter && hasAtLeastOneBase
        
        // Debug logging
        print("🔍 Validation Check:")
        print("  - Has Flyer: \(hasFlyer)")
        print("  - Has Spotter: \(hasSpotter)")
        print("  - Has At Least One Base: \(hasAtLeastOneBase)")
        print("  - Form Valid: \(isValid)")
        
        return isValid
    }
    
    private func clearAllSelections() {
        selectedFlyerId = nil
        selectedSpotterId = nil
        selectedMainBaseId = nil
        selectedSideBaseId = nil
        selectedFrontSpotId = nil
        groupName = "Select a Flyer"
    }
    
    private func createStuntGroup() {
        guard isFormValid else {
            validationMessage = "Please select at least a flyer, spotter, and one base."
            showValidationError = true
            return
        }
        
        Task {
            await saveStuntGroup()
        }
    }
    
    private func saveStuntGroup() async {
        guard !isSaving else { return }
        
        isSaving = true
        saveError = nil
        
        stuntGroupViewModel.setTeam(team)
        stuntGroupViewModel.selectedFlyer = athlete(for: selectedFlyerId)
        stuntGroupViewModel.selectedSpotter = athlete(for: selectedSpotterId)
        stuntGroupViewModel.selectedMainBase = athlete(for: selectedMainBaseId)
        stuntGroupViewModel.selectedSideBase = athlete(for: selectedSideBaseId)
        stuntGroupViewModel.selectedFrontSpot = athlete(for: selectedFrontSpotId)
        stuntGroupViewModel.newStuntGroupName = athlete(for: selectedFlyerId)?.name ?? "New Stunt Group"
        
        do {
            try await stuntGroupViewModel.addStuntGroup()
            
            await MainActor.run {
                isSaving = false
                dismiss()
            }
        } catch {
            await MainActor.run {
                isSaving = false
                saveError = error.localizedDescription
                showSaveError = true
            }
        }
    }
}

#Preview {
    let context = PersistenceController.shared.container.viewContext
    let team = Team(context: context)
    team.id = UUID()
    team.name = "Sample Team"
    team.createdDate = Date()
    return AddStuntGroupView(team: team)
        .environmentObject(AppStateManager.shared.stuntGroupViewModel)
}
