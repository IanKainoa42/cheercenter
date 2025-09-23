import SwiftUI
import CoreData

struct MultiAttemptStuntGroupView: View {
    let skill: Skill
    @EnvironmentObject var skillViewModel: SkillViewModel
    @EnvironmentObject var stuntGroupViewModel: StuntGroupViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    
    @State private var attemptCount: Int = 1
    @State private var showingStuntGroupManagement = false
    @State private var showingAddStuntGroup = false
    
    @FetchRequest private var stuntGroups: FetchedResults<StuntGroup>
    @FetchRequest private var attempts: FetchedResults<SkillAttempt>
    
    init(skill: Skill) {
        self.skill = skill
        self._attemptCount = State(initialValue: Int(skill.attemptCount))
        
        let team = skill.section?.routine?.team
        self._stuntGroups = FetchRequest<StuntGroup>(
            sortDescriptors: [NSSortDescriptor(keyPath: \StuntGroup.name, ascending: true)],
            predicate: team != nil ? NSPredicate(format: "team == %@", team!) : nil
        )
        
        self._attempts = FetchRequest<SkillAttempt>(
            sortDescriptors: [NSSortDescriptor(keyPath: \SkillAttempt.attemptNumber, ascending: true)],
            predicate: NSPredicate(format: "skill == %@", skill)
        )
    }
    
    private var assignedAttempts: Int {
        attempts.filter { $0.isAssigned }.count
    }
    
    private var unassignedAttempts: Int {
        attemptCount - assignedAttempts
    }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 16) {
                // Header
                SkillHeaderView(skill: skill, skillViewModel: skillViewModel)
                
                // Attempt Count Selector
                VStack(spacing: 12) {
                    HStack {
                        Text("Number of Attempts")
                            .font(.headline)
                        Spacer()
                        Stepper(value: $attemptCount, in: 1...10) {
                            Text("\(attemptCount)")
                                .font(.title2)
                                .fontWeight(.bold)
                                .foregroundColor(.blue)
                        }
                    }
                    
                    // Warning for incomplete assignments
                    if unassignedAttempts > 0 {
                        HStack {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundColor(.orange)
                            Text("You have \(attemptCount) attempts planned but only \(assignedAttempts) stunt group\(assignedAttempts == 1 ? "" : "s") assigned")
                                .font(.caption)
                                .foregroundColor(.orange)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Color.orange.opacity(0.1))
                        .cornerRadius(8)
                    } else if attemptCount > 0 {
                        HStack {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(.green)
                            Text("All \(attemptCount) attempts have stunt groups assigned")
                                .font(.caption)
                                .foregroundColor(.green)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Color.green.opacity(0.1))
                        .cornerRadius(8)
                    }
                }
                .padding()
                .background(Color(UIColor.systemGray6))
                .cornerRadius(12)
                .padding(.horizontal)
                
                // Attempts List
                if attemptCount > 0 {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Attempt Assignments")
                                .font(.headline)
                            Spacer()
                            Button("Manage Groups") {
                                showingStuntGroupManagement = true
                            }
                            .font(.caption)
                            .foregroundColor(.blue)
                        }
                        .padding(.horizontal)
                        
                        List {
                            ForEach(1...attemptCount, id: \.self) { attemptNumber in
                                AttemptRowView(
                                    attemptNumber: attemptNumber,
                                    skill: skill,
                                    stuntGroups: Array(stuntGroups),
                                    skillViewModel: skillViewModel,
                                    viewContext: viewContext
                                )
                            }
                        }
                        .listStyle(PlainListStyle())
                    }
                }
                
                Spacer()
            }
            .navigationTitle("Multi-Attempt Assignment")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") { saveChanges() }
                }
            }
            .sheet(isPresented: $showingStuntGroupManagement) {
                if let team = skill.section?.routine?.team as? Team {
                    StuntGroupManagementView(team: team)
                        .environmentObject(stuntGroupViewModel)
                }
            }
            .sheet(isPresented: $showingAddStuntGroup) {
                if let team = skill.section?.routine?.team as? Team {
                    AddStuntGroupView(team: team)
                        .environmentObject(stuntGroupViewModel)
                }
            }
            .onChange(of: attemptCount) { _, newValue in
                updateAttemptsCount(newValue)
            }
        }
    }
    
    private func updateAttemptsCount(_ newCount: Int) {
        Task {
            await skillViewModel.updateSkillAttemptCount(skill, newCount: newCount, context: viewContext)
        }
    }
    
    private func saveChanges() {
        Task {
            await skillViewModel.updateSkillAttemptCount(skill, newCount: attemptCount, context: viewContext)
        }
        dismiss()
    }
}

struct AttemptRowView: View {
    let attemptNumber: Int
    let skill: Skill
    let stuntGroups: [StuntGroup]
    let skillViewModel: SkillViewModel
    let viewContext: NSManagedObjectContext
    
    @State private var showingAssignmentSheet = false
    
    private var currentAttempt: SkillAttempt? {
        skill.attempts?.first { attempt in
            (attempt as? SkillAttempt)?.attemptNumber == Int16(attemptNumber)
        } as? SkillAttempt
    }
    
    private var assignedStuntGroup: StuntGroup? {
        currentAttempt?.stuntGroup
    }
    
    private var isAssigned: Bool {
        currentAttempt?.isAssigned ?? false
    }
    
    var body: some View {
        HStack {
            // Attempt number
            Text("Attempt \(attemptNumber)")
                .font(.headline)
                .fontWeight(.medium)
                .frame(width: 80, alignment: .leading)
            
            // Assignment status
            if isAssigned, let stuntGroup = assignedStuntGroup {
                VStack(alignment: .leading, spacing: 4) {
                    Text(stuntGroup.name ?? "Unnamed Group")
                        .font(.body)
                        .fontWeight(.medium)
                    
                    if let flyer = stuntGroup.flyer {
                        Text("Flyer: \(flyer.name ?? "Unknown")")
                            .font(.caption)
                            .foregroundColor(.blue)
                    }
                    
                    HStack(spacing: 8) {
                        PositionChip(position: "S", athlete: stuntGroup.spotter, color: .green)
                        PositionChip(position: "MB", athlete: stuntGroup.mainBase, color: .orange)
                        PositionChip(position: "SB", athlete: stuntGroup.sideBase, color: .purple)
                        PositionChip(position: "FS", athlete: stuntGroup.frontSpot, color: .red)
                    }
                }
                
                Spacer()
                
                Button("Change") {
                    showingAssignmentSheet = true
                }
                .font(.caption)
                .foregroundColor(.blue)
            } else {
                VStack(alignment: .leading, spacing: 4) {
                    Text("No stunt group assigned")
                        .font(.body)
                        .foregroundColor(.secondary)
                    
                    Text("Tap to assign a stunt group")
                        .font(.caption)
                        .foregroundColor(.blue)
                }
                
                Spacer()
                
                Button("Assign") {
                    showingAssignmentSheet = true
                }
                .font(.caption)
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
            }
        }
        .padding(.vertical, 8)
        .contentShape(Rectangle())
        .onTapGesture {
            showingAssignmentSheet = true
        }
        .sheet(isPresented: $showingAssignmentSheet) {
            AttemptAssignmentSheet(
                attemptNumber: attemptNumber,
                skill: skill,
                stuntGroups: stuntGroups,
                skillViewModel: skillViewModel,
                viewContext: viewContext
            )
        }
    }
}

struct AttemptAssignmentSheet: View {
    let attemptNumber: Int
    let skill: Skill
    let stuntGroups: [StuntGroup]
    let skillViewModel: SkillViewModel
    let viewContext: NSManagedObjectContext
    
    @Environment(\.dismiss) private var dismiss
    @State private var selectedStuntGroup: StuntGroup?
    
    private var currentAttempt: SkillAttempt? {
        skill.attempts?.first { attempt in
            (attempt as? SkillAttempt)?.attemptNumber == Int16(attemptNumber)
        } as? SkillAttempt
    }
    
    init(attemptNumber: Int, skill: Skill, stuntGroups: [StuntGroup], skillViewModel: SkillViewModel, viewContext: NSManagedObjectContext) {
        self.attemptNumber = attemptNumber
        self.skill = skill
        self.stuntGroups = stuntGroups
        self.skillViewModel = skillViewModel
        self.viewContext = viewContext
        
        // Set initial selection
        if let currentAttempt = skill.attempts?.first(where: { attempt in
            (attempt as? SkillAttempt)?.attemptNumber == Int16(attemptNumber)
        }) as? SkillAttempt, let stuntGroup = currentAttempt.stuntGroup {
            self._selectedStuntGroup = State(initialValue: stuntGroup)
        }
    }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 16) {
                Text("Assign Stunt Group for Attempt \(attemptNumber)")
                    .font(.title2)
                    .fontWeight(.bold)
                    .padding()
                
                if stuntGroups.isEmpty {
                    VStack(spacing: 16) {
                        Image(systemName: "person.3.fill")
                            .font(.system(size: 48))
                            .foregroundColor(.secondary)
                        
                        Text("No stunt groups available")
                            .font(.headline)
                        
                        Text("Create stunt groups first to assign them to attempts")
                            .font(.body)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding()
                } else {
                    List {
                        ForEach(stuntGroups, id: \.id) { stuntGroup in
                            StuntGroupSelectionRow(
                                stuntGroup: stuntGroup,
                                isSelected: selectedStuntGroup?.id == stuntGroup.id,
                                onSelect: { selectedStuntGroup = stuntGroup }
                            )
                        }
                    }
                    .listStyle(PlainListStyle())
                }
                
                Spacer()
            }
            .navigationTitle("Select Stunt Group")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") { saveAssignment() }
                        .disabled(selectedStuntGroup == nil)
                }
            }
        }
    }
    
    private func saveAssignment() {
        Task {
            await skillViewModel.assignStuntGroupToAttempt(
                skill,
                attemptNumber: attemptNumber,
                stuntGroup: selectedStuntGroup,
                context: viewContext
            )
        }
        dismiss()
    }
}

struct StuntGroupSelectionRow: View {
    let stuntGroup: StuntGroup
    let isSelected: Bool
    let onSelect: () -> Void
    
    var body: some View {
        HStack {
            Button(action: onSelect) {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .foregroundColor(isSelected ? .blue : .gray)
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(stuntGroup.name ?? "Unnamed Group")
                    .font(.body)
                    .fontWeight(.medium)
                
                if let flyer = stuntGroup.flyer {
                    Text("Flyer: \(flyer.name ?? "Unknown")")
                        .font(.caption)
                        .foregroundColor(.blue)
                }
                
                HStack(spacing: 8) {
                    PositionChip(position: "S", athlete: stuntGroup.spotter, color: .green)
                    PositionChip(position: "MB", athlete: stuntGroup.mainBase, color: .orange)
                    PositionChip(position: "SB", athlete: stuntGroup.sideBase, color: .purple)
                    PositionChip(position: "FS", athlete: stuntGroup.frontSpot, color: .red)
                }
            }
            
            Spacer()
        }
        .contentShape(Rectangle())
        .onTapGesture { onSelect() }
    }
}

#Preview {
    MultiAttemptStuntGroupView(skill: {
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
