import SwiftUI
import CoreData

struct DynamicStuntPositionView: View {
    let skill: Skill
    let attemptNumber: Int? // Optional - if provided, this is for a specific attempt
    @EnvironmentObject var skillViewModel: SkillViewModel
    @EnvironmentObject var stuntGroupViewModel: StuntGroupViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    
    // State for athlete selections
    @State private var selectedFlyerId: NSManagedObjectID?
    @State private var selectedSpotterId: NSManagedObjectID?
    @State private var selectedMainBaseId: NSManagedObjectID?
    @State private var selectedSideBaseId: NSManagedObjectID?
    @State private var selectedFrontSpotId: NSManagedObjectID?
    
    @State private var isAssigning = false
    
    @FetchRequest private var athletes: FetchedResults<Athlete>
    
    private var currentAttempt: SkillAttempt? {
        guard let attemptNumber = attemptNumber else { return nil }
        return skill.attempts?.first { attempt in
            (attempt as? SkillAttempt)?.attemptNumber == Int16(attemptNumber)
        } as? SkillAttempt
    }
    
    private var isMultiAttempt: Bool {
        return attemptNumber != nil
    }
    
    init(skill: Skill, attemptNumber: Int? = nil) {
        self.skill = skill
        self.attemptNumber = attemptNumber
        // Get athletes from the same team as this skill's routine
        _ = skill.routine?.team ?? skill.section?.routine?.team
        
        self._athletes = CoreDataRequestBuilder.createAthleteFetchRequest(from: skill)
    }
    
    var body: some View {
        VStack(spacing: 20) {
                // Skill Header
                skillHeaderView
                
                // Position Assignment Section
                ScrollView {
                    VStack(spacing: 16) {
                        Text("Assign Athletes to Stunt Positions")
                            .font(.headline)
                            .padding(.top)
                        
                        // Flyer Position
                        positionPicker(
                            title: "Flyer",
                            systemImage: "figure.arms.open",
                            selectedId: $selectedFlyerId,
                            color: .blue
                        )
                        
                        // Spotter Position
                        positionPicker(
                            title: "Spotter",
                            systemImage: "person.fill",
                            selectedId: $selectedSpotterId,
                            color: .green
                        )
                        
                        // Main Base Position
                        positionPicker(
                            title: "Main Base",
                            systemImage: "person.fill",
                            selectedId: $selectedMainBaseId,
                            color: .orange
                        )
                        
                        // Side Base Position
                        positionPicker(
                            title: "Side Base",
                            systemImage: "person.fill",
                            selectedId: $selectedSideBaseId,
                            color: .purple
                        )
                        
                        // Front Spot Position
                        positionPicker(
                            title: "Front Spot",
                            systemImage: "person.fill",
                            selectedId: $selectedFrontSpotId,
                            color: .red
                        )
                        
                        // Assignment Summary
                        if hasAnyAssignments {
                            assignmentSummaryView
                        }
                    }
                    .padding()
                }
                
                // Action Buttons
                HStack(spacing: 16) {
                    Button("Clear All") {
                        clearAllSelections()
                    }
                    .buttonStyle(.bordered)
                    .disabled(!hasAnyAssignments)
                    
                    Button("Assign Positions") {
                        assignPositions()
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(!hasAnyAssignments || isAssigning)
                    .loading(isAssigning)
                }
                .padding()
        }
        .navigationTitle("Stunt Positions")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button("Cancel") { dismiss() }
            }
        }
        .onAppear {
            loadExistingAssignments()
        }
    }
    
    private var skillHeaderView: some View {
        VStack(spacing: 8) {
            HStack {
                if isMultiAttempt, let attemptNumber = attemptNumber {
                    Text("\(skill.name ?? "Unnamed Skill") - Attempt \(attemptNumber)")
                        .font(.title2)
                        .fontWeight(.bold)
                } else {
                    Text(skill.name ?? "Unnamed Skill")
                        .font(.title2)
                        .fontWeight(.bold)
                }
                
                if skill.isSequence {
                    Image(systemName: "arrow.triangle.2.circlepath")
                        .foregroundColor(.blue)
                }
            }
            
            Text(skill.difficulty ?? "Unknown")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .padding(.horizontal, 12)
                .padding(.vertical, 4)
                .background(Color(UIColor.systemGray5))
                .cornerRadius(8)
        }
        .padding()
        .background(Color(UIColor.systemGray6))
        .cornerRadius(12)
        .padding(.horizontal)
    }
    
    private func positionPicker(
        title: String,
        systemImage: String,
        selectedId: Binding<NSManagedObjectID?>,
        color: Color
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: systemImage)
                    .foregroundColor(color)
                Text(title)
                    .font(.headline)
                    .foregroundColor(color)
                Spacer()
            }
            
            Picker("Select \(title)", selection: selectedId) {
                Text("None")
                    .tag(nil as NSManagedObjectID?)
                
                ForEach(availableAthletes(excluding: selectedId.wrappedValue), id: \.objectID) { athlete in
                    Text(AthleteNameFormatter.shortName(for: athlete))
                        .tag(athlete.objectID as NSManagedObjectID?)
                }
            }
            .pickerStyle(.menu)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(Color(UIColor.systemGray6))
            .cornerRadius(8)
        }
    }
    
    private var assignmentSummaryView: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Assignment Summary")
                .font(.headline)
                .foregroundColor(.primary)
            
            VStack(alignment: .leading, spacing: 4) {
                if let athlete = athlete(for: selectedFlyerId) {
                    positionSummaryRow(position: "Flyer", athlete: athlete, color: .blue)
                }
                if let athlete = athlete(for: selectedSpotterId) {
                    positionSummaryRow(position: "Spotter", athlete: athlete, color: .green)
                }
                if let athlete = athlete(for: selectedMainBaseId) {
                    positionSummaryRow(position: "Main Base", athlete: athlete, color: .orange)
                }
                if let athlete = athlete(for: selectedSideBaseId) {
                    positionSummaryRow(position: "Side Base", athlete: athlete, color: .purple)
                }
                if let athlete = athlete(for: selectedFrontSpotId) {
                    positionSummaryRow(position: "Front Spot", athlete: athlete, color: .red)
                }
            }
        }
        .padding()
        .background(Color.blue.opacity(0.1))
        .cornerRadius(12)
    }
    
    private func positionSummaryRow(position: String, athlete: Athlete, color: Color) -> some View {
        HStack {
            Circle()
                .fill(color)
                .frame(width: 8, height: 8)
            Text("\(position): \(AthleteNameFormatter.shortName(for: athlete))")
                .font(.body)
            Spacer()
        }
    }
    
    private var hasAnyAssignments: Bool {
        selectedFlyerId != nil ||
        selectedSpotterId != nil ||
        selectedMainBaseId != nil ||
        selectedSideBaseId != nil ||
        selectedFrontSpotId != nil
    }
    
    private func availableAthletes(excluding currentSelection: NSManagedObjectID?) -> [Athlete] {
        let selectedIds: Set<NSManagedObjectID> = Set([
            selectedFlyerId,
            selectedSpotterId,
            selectedMainBaseId,
            selectedSideBaseId,
            selectedFrontSpotId
        ].compactMap { $0 })
        
        return athletes.filter { athlete in
            // Include if not already selected for another position
            // Or if this is the current position's selection
            !selectedIds.contains(athlete.objectID) || athlete.objectID == currentSelection
        }
    }
    
    private func athlete(for id: NSManagedObjectID?) -> Athlete? {
        guard let id = id else { return nil }
        return athletes.first { $0.objectID == id }
    }
    
    private func clearAllSelections() {
        selectedFlyerId = nil
        selectedSpotterId = nil
        selectedMainBaseId = nil
        selectedSideBaseId = nil
        selectedFrontSpotId = nil
    }
    
    private func loadExistingAssignments() {
        if isMultiAttempt {
            // For multi-attempt skills, load from the specific attempt's stunt group
            if let attempt = currentAttempt, let stuntGroup = attempt.stuntGroup {
                selectedFlyerId = stuntGroup.flyer?.objectID
                selectedSpotterId = stuntGroup.spotter?.objectID
                selectedMainBaseId = stuntGroup.mainBase?.objectID
                selectedSideBaseId = stuntGroup.sideBase?.objectID
                selectedFrontSpotId = stuntGroup.frontSpot?.objectID
            }
        } else {
            // For single attempt skills, load from the skill's stunt groups
            if let stuntGroups = skill.stuntGroups as? Set<StuntGroup>,
               let stuntGroup = stuntGroups.first {
                selectedFlyerId = stuntGroup.flyer?.objectID
                selectedSpotterId = stuntGroup.spotter?.objectID
                selectedMainBaseId = stuntGroup.mainBase?.objectID
                selectedSideBaseId = stuntGroup.sideBase?.objectID
                selectedFrontSpotId = stuntGroup.frontSpot?.objectID
            }
        }
    }
    
    private func assignPositions() {
        guard hasAnyAssignments else { return }
        
        isAssigning = true
        
        Task {
            await createOrUpdateStuntGroup()
            
            await MainActor.run {
                isAssigning = false
                dismiss()
            }
        }
    }
    
    private func createOrUpdateStuntGroup() async {
        guard let team = skill.routine?.team as? Team else { return }
        
        if isMultiAttempt, let attemptNumber = attemptNumber {
            // For multi-attempt skills, assign to specific attempt
            await stuntGroupViewModel.createDynamicStuntGroupForAttempt(
                skill: skill,
                attemptNumber: attemptNumber,
                team: team,
                flyer: athlete(for: selectedFlyerId),
                spotter: athlete(for: selectedSpotterId),
                mainBase: athlete(for: selectedMainBaseId),
                sideBase: athlete(for: selectedSideBaseId),
                frontSpot: athlete(for: selectedFrontSpotId),
                context: viewContext
            )
        } else {
            // For single attempt skills, use the standard method
            await stuntGroupViewModel.createDynamicStuntGroup(
                for: skill,
                team: team,
                flyer: athlete(for: selectedFlyerId),
                spotter: athlete(for: selectedSpotterId),
                mainBase: athlete(for: selectedMainBaseId),
                sideBase: athlete(for: selectedSideBaseId),
                frontSpot: athlete(for: selectedFrontSpotId),
                context: viewContext
            )
        }
        
        // Verify the assignment was saved
        await MainActor.run {
            viewContext.refreshAllObjects()
            if isMultiAttempt {
                let assignedAttempts = skillViewModel.getAssignedAttemptsCount(skill)
                print("✅ Verification: Skill '\(skill.name ?? "Unknown")' now has \(assignedAttempts) assigned attempts")
            } else {
                let stuntGroupCount = skill.stuntGroups?.count ?? 0
                print("✅ Verification: Skill '\(skill.name ?? "Unknown")' now has \(stuntGroupCount) stunt groups")
            }
        }
    }
}

// Extension to add loading modifier to Button
extension View {
    func loading(_ isLoading: Bool) -> some View {
        self.disabled(isLoading)
            .overlay(
                isLoading ? 
                ProgressView()
                    .scaleEffect(0.8)
                : nil
            )
    }
}

#Preview {
    DynamicStuntPositionView(skill: {
        let context = PersistenceController.shared.container.viewContext
        let skill = Skill(context: context)
        skill.id = UUID()
        skill.name = "Liberty"
        skill.difficulty = "Intermediate"
        return skill
    }())
    .environmentObject(SkillViewModel())
    .environmentObject(StuntGroupViewModel())
}
