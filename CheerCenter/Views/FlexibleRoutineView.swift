import SwiftUI
import CoreData
import Foundation

/// New flexible routine view that groups skills by section metadata instead of using Section entities
struct FlexibleRoutineView: View {
    let routine: Routine
    @StateObject private var skillViewModel = SkillViewModel()
    @Environment(\.managedObjectContext) private var viewContext
    @State private var showingAddSkill = false
    @State private var showingBulkAdd = false
    @State private var showingEditSkill = false
    @State private var showingAthleteAssignment = false
    @State private var showingBulkAssignment = false
    @State private var selectedSkill: Skill?
    @State private var skillToEdit: Skill?
    @State private var skillToAssign: Skill?
    @State private var selectedSkills: [Skill] = []
    @State private var isMultiSelectMode = false
    @State private var selectedSectionName = "Opening"
    @State private var showingSectionManagement = false
    
    // Performance optimization: debounce UI updates
    @StateObject private var uiDebouncer = GestureDebouncer(delay: 0.1)
    
    @FetchRequest private var skills: FetchedResults<Skill>
    
    init(routine: Routine) {
        self.routine = routine
        self._skills = FetchRequest<Skill>(
            sortDescriptors: [
                NSSortDescriptor(keyPath: \Skill.sectionOrder, ascending: true),
                NSSortDescriptor(keyPath: \Skill.name, ascending: true)
            ],
            predicate: NSPredicate(format: "routine == %@", routine)
        )
    }
    
    private var groupedSkills: [String: [Skill]] {
        Dictionary(grouping: skills) { skill in
            skill.sectionName ?? "Unassigned"
        }
    }
    
    private var sectionOrder: [String] {
        let sections = groupedSkills.keys.sorted { first, second in
            let order1 = skills.first { $0.sectionName == first }?.sectionOrder ?? 0
            let order2 = skills.first { $0.sectionName == second }?.sectionOrder ?? 0
            return order1 < order2
        }
        return sections
    }
    
    var body: some View {
        VStack(spacing: 0) {
            if skills.isEmpty {
                emptyStateView
            } else {
                // Enhanced routine view with better organization
                VStack(spacing: 0) {
                    // Routine summary header
                    routineSummaryHeader
                    
                    // Skills list with enhanced sections
                    List {
                        ForEach(sectionOrder, id: \.self) { sectionName in
                            SwiftUI.Section(header: EnhancedSectionHeaderView(
                                sectionName: sectionName,
                                skills: groupedSkills[sectionName] ?? [],
                                skillViewModel: skillViewModel
                            )) {
                                ForEach(groupedSkills[sectionName] ?? [], id: \.objectID) { skill in
                                    EnhancedSkillRowView(
                                        skill: skill,
                                        isMultiSelectMode: isMultiSelectMode,
                                        isSelected: selectedSkills.contains(skill),
                                        onEdit: {
                                            skillToEdit = skill
                                            showingEditSkill = true
                                        },
                                        onAssignAthletes: {
                                            skillToAssign = skill
                                            showingAthleteAssignment = true
                                        },
                                        onToggleSelection: {
                                            // Debounce UI updates to prevent excessive re-renders
                                            uiDebouncer.debounce {
                                                if selectedSkills.contains(skill) {
                                                    selectedSkills.removeAll { $0 == skill }
                                                } else {
                                                    selectedSkills.append(skill)
                                                }
                                            }
                                        }
                                    )
                                    .environmentObject(skillViewModel)
                                }
                                .onDelete { indexSet in
                                    deleteSkills(at: indexSet, in: sectionName)
                                }
                            }
                        }
                    }
                    .listStyle(.insetGrouped)
                }
            }
        }
        .navigationTitle("Routine")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Menu {
                    Button("Add Skill") {
                        selectedSectionName = "Opening"
                        showingAddSkill = true
                    }
                    Button("Bulk Add Skills") {
                        selectedSectionName = "Opening"
                        showingBulkAdd = true
                    }
                    Button("Bulk Assign Athletes") {
                        isMultiSelectMode = true
                    }
                    Button("Manage Sections") {
                        showingSectionManagement = true
                    }
                    Divider()
                    Button("Routine Scoring") {
                        // This would navigate to scoring view
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
            
            if isMultiSelectMode {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        isMultiSelectMode = false
                        selectedSkills.removeAll()
                    }
                }
            }
            
            if isMultiSelectMode && !selectedSkills.isEmpty {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Assign (\(selectedSkills.count))") {
                        showingBulkAssignment = true
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
        }
        .sheet(isPresented: $showingAddSkill) {
            AddSkillView(routine: routine, sectionName: selectedSectionName)
                .environmentObject(skillViewModel)
        }
        .sheet(isPresented: $showingBulkAdd) {
            BulkAddSkillsView(routine: routine, sectionName: selectedSectionName)
                .environmentObject(skillViewModel)
        }
        .sheet(isPresented: $showingBulkAssignment) {
            if !selectedSkills.isEmpty {
                MultiSkillAssignmentView(skills: selectedSkills)
                    .environmentObject(skillViewModel)
                    .onDisappear {
                        isMultiSelectMode = false
                        selectedSkills.removeAll()
                    }
            }
        }
        .sheet(isPresented: $showingEditSkill) {
            if let skill = skillToEdit {
                EditSkillView(skill: skill)
                    .environmentObject(skillViewModel)
            } else {
                VStack {
                    Text("No skill selected")
                        .font(.title2)
                        .padding()
                    Button("Close") {
                        showingEditSkill = false
                    }
                    .buttonStyle(.bordered)
                }
            }
        }
        .sheet(isPresented: $showingAthleteAssignment) {
            if let skill = skillToAssign {
                SkillAssignmentView(skill: skill)
                    .environmentObject(skillViewModel)
            } else {
                VStack {
                    Text("No skill selected")
                        .font(.title2)
                        .padding()
                    Button("Close") {
                        showingAthleteAssignment = false
                    }
                    .buttonStyle(.bordered)
                }
            }
        }
        .sheet(isPresented: $showingSectionManagement) {
            SectionManagementView(routine: routine)
        }
        .onChange(of: showingEditSkill) { oldValue, newValue in
            if newValue {
                // Edit sheet opening
            }
        }
        .onChange(of: showingAthleteAssignment) { oldValue, newValue in
            if newValue {
                // Athlete assignment sheet opening
            }
        }
    }
    
    private func deleteSkills(at indexSet: IndexSet, in sectionName: String) {
        guard let sectionSkills = groupedSkills[sectionName] else { return }
        
        for index in indexSet {
            let skill = sectionSkills[index]
            skillViewModel.deleteSkill(skill, context: viewContext)
        }
    }
    
    // MARK: - Computed Properties
    
    private var totalSkills: Int { skills.count }
    private var totalSkillInstances: Int { 
        skillViewModel.getTotalSkillInstances(for: Array(skills))
    }
    private var assignedSkills: Int { 
        skills.filter { !($0.athletes?.allObjects.isEmpty ?? true) }.count 
    }
    private var uniqueSections: Int {
        Set(skills.compactMap { $0.sectionName }).count
    }
    
    // MARK: - View Components
    
    private var emptyStateView: some View {
        VStack(spacing: 24) {
            Image(systemName: "star.circle")
                .font(.system(size: 64))
                .foregroundColor(.secondary.opacity(0.7))

            VStack(spacing: 8) {
                Text("No skills yet")
                    .font(.title2)
                    .fontWeight(.semibold)
                    .foregroundColor(.primary)

                Text("Add skills to build your routine")
                    .font(.body)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }

            VStack(spacing: 12) {
                Button(action: {
                    selectedSectionName = "Opening"
                    showingAddSkill = true
                }) {
                    Label("Add First Skill", systemImage: "plus.square.on.square")
                        .font(.headline)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 10)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.regular)
                
                Button(action: {
                    selectedSectionName = "Opening"
                    showingBulkAdd = true
                }) {
                    Label("Bulk Add Skills", systemImage: "plus.rectangle.on.rectangle")
                        .font(.subheadline)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                }
                .buttonStyle(.bordered)
                .controlSize(.regular)
            }
        }
        .padding(.vertical, 48)
        .padding(.horizontal)
    }
    
    private var routineSummaryHeader: some View {
        VStack(spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Routine Summary")
                        .font(.headline)
                        .foregroundColor(.primary)
                    
                    Text("\(uniqueSections) sections • \(totalSkills) skills • \(totalSkillInstances) attempts")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                // Progress indicator
                VStack(alignment: .trailing, spacing: 4) {
                    Text("\(assignedSkills)/\(totalSkills)")
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundColor(.primary)
                    
                    Text("assigned")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
            
            // Progress bar
            ProgressView(value: Double(assignedSkills), total: Double(totalSkills))
                .progressViewStyle(LinearProgressViewStyle())
                .scaleEffect(x: 1, y: 1.5, anchor: .center)
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(.secondarySystemBackground))
        )
        .padding(.horizontal)
        .padding(.top, 8)
    }
}

/// Enhanced header view for each section
struct EnhancedSectionHeaderView: View {
    let sectionName: String
    let skills: [Skill]
    let skillViewModel: SkillViewModel
    
    private var assignedSkillsCount: Int {
        skills.filter { !($0.athletes?.allObjects.isEmpty ?? true) }.count
    }
    
    private var skillInstancesCount: Int {
        skillViewModel.getTotalSkillInstances(for: skills)
    }
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(sectionName)
                    .font(.headline)
                    .fontWeight(.semibold)
                    .foregroundColor(.primary)
                
                Text("\(assignedSkillsCount)/\(skills.count) assigned • \(skillInstancesCount) attempts")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            // Section-specific actions
            HStack(spacing: 8) {
                if sectionName.lowercased().contains("jump") {
                    Button("Jump Slots") {
                        // Jump slots management - to be implemented
                    }
                    .font(.caption)
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }
                
                // Section completion indicator
                if assignedSkillsCount == skills.count && skills.count > 0 {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.green)
                        .font(.caption)
                } else if skills.count > 0 {
                    // Show assignment progress
                    Text("\(assignedSkillsCount)/\(skills.count)")
                        .font(.caption2)
                        .fontWeight(.medium)
                        .foregroundColor(.orange)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.orange.opacity(0.1))
                        .cornerRadius(4)
                }
            }
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 4)
    }
}

/// Header view for each section (legacy)
struct SectionHeaderView: View {
    let sectionName: String
    
    var body: some View {
        HStack {
            Text(sectionName)
                .font(.headline)
                .foregroundColor(.primary)
            
            Spacer()
            
            // Add specialized features based on section type
            if sectionName.lowercased().contains("jump") {
                Button("Jump Slots") {
                    // Jump slots management - to be implemented
                    // This could show a view for managing jump positions/slots
                }
                .font(.caption)
                .buttonStyle(.bordered)
                .controlSize(.small)
            }
        }
        .padding(.vertical, 4)
    }
}

/// Enhanced skill row view for flexible routine
struct EnhancedSkillRowView: View {
    let skill: Skill
    let isMultiSelectMode: Bool
    let isSelected: Bool
    let onEdit: () -> Void
    let onAssignAthletes: () -> Void
    let onToggleSelection: () -> Void
    @EnvironmentObject var skillViewModel: SkillViewModel
    
    private var isAssigned: Bool {
        !(skill.athletes?.allObjects.isEmpty ?? true)
    }
    
    private var athleteCount: Int {
        skill.athletes?.count ?? 0
    }
    
    private var skillInstances: Int {
        skillViewModel.getSkillInstances(for: skill)
    }
    
    var body: some View {
        HStack(spacing: 12) {
            // Selection indicator for multi-select mode
            if isMultiSelectMode {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundColor(isSelected ? .blue : .gray)
                    .highPriorityTapGesture {
                        // Lightweight gesture handler - just toggle selection state
                        onToggleSelection()
                    }
            }
            
            // Skill icon based on assignment status
            Image(systemName: isAssigned ? "person.circle.fill" : "person.circle")
                .font(.title2)
                .foregroundColor(isAssigned ? .green : .gray)
            
            VStack(alignment: .leading, spacing: 6) {
                Text(skill.name ?? "Unnamed Skill")
                    .font(.headline)
                    .foregroundColor(.primary)
                
                HStack(spacing: 8) {
                    // Difficulty badge
                    Text(skill.difficulty ?? "Unknown")
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundColor(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(difficultyColor(skill.difficulty ?? ""))
                        .cornerRadius(6)
                    
                    // Assignment status
                    HStack(spacing: 4) {
                        Image(systemName: isAssigned ? "checkmark.circle.fill" : "exclamationmark.circle")
                            .font(.caption2)
                            .foregroundColor(isAssigned ? .green : .orange)
                        
                        Text(assignmentText)
                            .font(.caption)
                            .foregroundColor(isAssigned ? .green : .orange)
                    }
                }
            }
            
            Spacer()
            
            if !isMultiSelectMode {
                HStack(spacing: 8) {
                    Button(action: onAssignAthletes) {
                        HStack(spacing: 4) {
                            Image(systemName: "person.badge.plus")
                                .font(.caption)
                            Text("Assign")
                                .font(.caption)
                                .fontWeight(.medium)
                        }
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .foregroundColor(.blue)
                    
                    Button(action: onEdit) {
                        Image(systemName: "pencil")
                            .font(.caption)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }
            }
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 4)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(isSelected ? Color.blue.opacity(0.1) : Color.clear)
        )
        .contentShape(Rectangle())
        .highPriorityTapGesture {
            // Lightweight gesture handler - avoid heavy work
            if isMultiSelectMode {
                onToggleSelection()
            }
        }
    }
    
    private var assignmentText: String {
        if athleteCount == 0 {
            return "Unassigned"
        } else if athleteCount == 1 {
            return "1 athlete"
        } else {
            return "\(athleteCount) athletes"
        }
    }
    
    private func difficultyColor(_ difficulty: String) -> Color {
        switch difficulty {
        case "Level Appropriate":
            return .blue
        case "Advanced Level Appropriate":
            return .orange
        case "Elite Level Appropriate":
            return .red
        case "Beginner":
            return .green
        case "Intermediate":
            return .yellow
        case "Advanced":
            return .orange
        case "Elite":
            return .red
        default:
            return .gray
        }
    }
}

/// Enhanced skill row view for flexible routine (legacy)
struct FlexibleSkillRowView: View {
    let skill: Skill
    let isMultiSelectMode: Bool
    let isSelected: Bool
    let onEdit: () -> Void
    let onAssignAthletes: () -> Void
    let onToggleSelection: () -> Void
    @EnvironmentObject var skillViewModel: SkillViewModel
    
    var body: some View {
        HStack {
            // Selection indicator for multi-select mode
            if isMultiSelectMode {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundColor(isSelected ? .blue : .gray)
                    .onTapGesture {
                        onToggleSelection()
                    }
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(skill.name ?? "Unnamed Skill")
                    .font(.headline)
                
                HStack {
                    Text(skill.difficulty ?? "Unknown")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(difficultyColor(skill.difficulty ?? "").opacity(0.2))
                        .cornerRadius(4)
                    
                    Text(getAssignmentText(for: skill))
                        .font(.caption)
                        .foregroundColor(.blue)
                }
            }
            
            Spacer()
            
            if !isMultiSelectMode {
                HStack(spacing: 8) {
                    Button("Assign Athletes") {
                        onAssignAthletes()
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .foregroundColor(.blue)
                    
                    Button("Edit") {
                        onEdit()
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }
            }
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
        .onTapGesture {
            if isMultiSelectMode {
                onToggleSelection()
            }
        }
    }
    
    private func getAssignmentText(for skill: Skill) -> String {
        let athleteCount = skill.athletes?.count ?? 0
        if athleteCount > 0 {
            if athleteCount == 1 {
                return "1 athlete (1 attempt)"
            } else {
                return "\(athleteCount) athletes (\(athleteCount) attempts)"
            }
        }
        return "No athletes assigned"
    }
    
    private func difficultyColor(_ difficulty: String) -> Color {
        switch difficulty {
        case "Level Appropriate":
            return .blue
        case "Advanced Level Appropriate":
            return .orange
        case "Elite Level Appropriate":
            return .red
        case "Beginner":
            return .green
        case "Intermediate":
            return .yellow
        case "Advanced":
            return .orange
        case "Elite":
            return .red
        default:
            return .gray
        }
    }
}

#Preview {
    FlexibleRoutineView(routine: {
        let context = PersistenceController.shared.container.viewContext
        let routine = Routine(context: context)
        routine.id = UUID()
        routine.createdDate = Date()
        return routine
    }())
}
