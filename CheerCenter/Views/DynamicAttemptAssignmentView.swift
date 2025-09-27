import SwiftUI
import CoreData

struct DynamicAttemptAssignmentView: View {
    let attemptNumber: Int
    let skill: Skill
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
    
    init(attemptNumber: Int, skill: Skill) {
        self.attemptNumber = attemptNumber
        self.skill = skill
        // Get athletes from the same team as this skill's routine
        let team = skill.routine?.team ?? skill.section?.routine?.team
        
        self._athletes = FetchRequest<Athlete>(
            sortDescriptors: [NSSortDescriptor(keyPath: \Athlete.name, ascending: true)],
            predicate: team != nil ? NSPredicate(format: "team == %@", team!) : NSPredicate(value: false)
        )
    }
    
    private var currentAttempt: SkillAttempt? {
        skill.attempts?.first { attempt in
            (attempt as? SkillAttempt)?.attemptNumber == Int16(attemptNumber)
        } as? SkillAttempt
    }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                // Header
                VStack(spacing: 8) {
                    HStack {
                        Text("\(skill.name ?? "Unknown Skill") - Attempt \(attemptNumber)")
                            .font(.title2)
                            .fontWeight(.bold)
                        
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
                    
                    Button("Assign to Attempt \(attemptNumber)") {
                        assignPositions()
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(!hasAnyAssignments || isAssigning)
                    .loading(isAssigning)
                }
                .padding()
            }
            .navigationTitle("Attempt \(attemptNumber)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
        .onAppear {
            loadExistingAssignments()
        }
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
                    Text(athlete.name ?? "Unnamed Athlete")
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
            Text("\(position): \(athlete.name ?? "Unknown")")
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
        // If attempt already has a stunt group assigned, load those assignments
        if let attempt = currentAttempt, let stuntGroup = attempt.stuntGroup {
            selectedFlyerId = stuntGroup.flyer?.objectID
            selectedSpotterId = stuntGroup.spotter?.objectID
            selectedMainBaseId = stuntGroup.mainBase?.objectID
            selectedSideBaseId = stuntGroup.sideBase?.objectID
            selectedFrontSpotId = stuntGroup.frontSpot?.objectID
        }
    }
    
    private func assignPositions() {
        guard hasAnyAssignments else { return }
        
        isAssigning = true
        
        Task {
            await createOrUpdateStuntGroupForAttempt()
            
            await MainActor.run {
                isAssigning = false
                dismiss()
            }
        }
    }
    
    private func createOrUpdateStuntGroupForAttempt() async {
        // Create or update stunt group for this specific attempt
        guard let team = skill.routine?.team as? Team else {
            return
        }
        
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
        
        // Refresh the view context to ensure UI updates
        await MainActor.run {
            viewContext.refreshAllObjects()
        }
    }
}

#Preview {
    DynamicAttemptAssignmentView(attemptNumber: 1, skill: {
        let context = PersistenceController.shared.container.viewContext
        let skill = Skill(context: context)
        skill.id = UUID()
        skill.name = "Liberty"
        skill.difficulty = "Intermediate"
        skill.attemptCount = 3
        return skill
    }())
    .environmentObject(SkillViewModel())
    .environmentObject(StuntGroupViewModel())
}
