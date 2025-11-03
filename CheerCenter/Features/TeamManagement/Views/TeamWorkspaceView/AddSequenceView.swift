import CoreData
import SwiftUI

struct AddSequenceView: View {
    let routine: Routine
    let onComplete: (String, String) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var sequenceName = ""
    @State private var selectedSectionName: String
    @State private var errorMessage: String?
    @State private var allStuntSkills: [OfficialSkill] = []
    @State private var isLoadingSkills = true
    @State private var selectedLevelFilter: Int? = nil // nil means "All Levels"

    private let sectionNames: [String]
    
    // Common quick options that aren't necessarily in official skills
    private let commonQuickOptions = [
        "Coed Elite", "Coed Max", "Coed 2-man", "Elite", "Max", "Open Coed"
    ]
    
    private var filteredSkills: [OfficialSkill] {
        if let level = selectedLevelFilter {
            return allStuntSkills.filter { $0.level == level }
        }
        return allStuntSkills
    }
    
    private var skillsByLevel: [Int: [OfficialSkill]] {
        Dictionary(grouping: filteredSkills) { $0.level }
    }

    init(routine: Routine, onComplete: @escaping (String, String) -> Void) {
        self.routine = routine
        self.onComplete = onComplete
        
        // Fetch available section names for the picker
        let skillService = SkillManagementService(context: routine.managedObjectContext!)
        let allSectionNames = skillService.getSectionNames(for: routine)
        self.sectionNames = allSectionNames.isEmpty ? ["Stunts"] : allSectionNames
        self._selectedSectionName = State(initialValue: allSectionNames.first ?? "Stunts")
    }
    
    var body: some View {
        NavigationStack {
            List {
                SwiftUI.Section("Sequence Details") {
                    TextField("Sequence Name (e.g., Coed Elite)", text: $sequenceName)
                        .textInputAutocapitalization(.words)
                        .autocorrectionDisabled()

                    Picker("Assign to Section", selection: $selectedSectionName) {
                        ForEach(sectionNames, id: \.self) { name in
                            Text(name).tag(name)
                        }
                    }
                }
                
                SwiftUI.Section("Common Options") {
                    ForEach(commonQuickOptions, id: \.self) { option in
                        Button(action: {
                            sequenceName = option
                        }) {
                            HStack {
                                Text(option)
                                    .foregroundColor(.primary)
                                if sequenceName == option {
                                    Spacer()
                                    Image(systemName: "checkmark")
                                        .foregroundColor(.blue)
                                }
                            }
                        }
                    }
                }
                
                if isLoadingSkills {
                    SwiftUI.Section {
                        HStack {
                            ProgressView()
                            Text("Loading stunt skills from all levels...")
                                .foregroundColor(.secondary)
                        }
                    }
                } else if !allStuntSkills.isEmpty {
                    SwiftUI.Section {
                        Picker("Filter by Level", selection: $selectedLevelFilter) {
                            Text("All Levels").tag(nil as Int?)
                            ForEach(1...6, id: \.self) { level in
                                Text("Level \(level)").tag(level as Int?)
                            }
                        }
                    }
                    
                    if filteredSkills.isEmpty {
                        SwiftUI.Section {
                            Text("No skills found for selected filter")
                                .foregroundColor(.secondary)
                        }
                    } else {
                        if selectedLevelFilter == nil {
                            // Group by level when showing all levels
                            ForEach(Array(skillsByLevel.keys.sorted()), id: \.self) { level in
                                SwiftUI.Section("Level \(level) Skills") {
                                    ForEach(skillsByLevel[level] ?? [], id: \.id) { skill in
                                        skillRow(skill)
                                    }
                                }
                            }
                        } else {
                            // Single list when filtered to one level
                            ForEach(filteredSkills, id: \.id) { skill in
                                skillRow(skill)
                            }
                        }
                    }
                }

                if let errorMessage {
                    SwiftUI.Section {
                        Text(errorMessage)
                            .foregroundColor(.red)
                    }
                }
            }
            .navigationTitle("New Stunt Sequence")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", action: { dismiss() })
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create", action: createSequence)
                        .disabled(sequenceName.isEmpty)
                }
            }
            .task {
                await loadAllStuntSkills()
            }
        }
    }
    
    @ViewBuilder
    private func skillRow(_ skill: OfficialSkill) -> some View {
        Button(action: {
            sequenceName = skill.name
        }) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(skill.name)
                        .foregroundColor(.primary)
                    if !skill.difficulty.isEmpty && skill.difficulty != "Level Appropriate" {
                        Text(skill.difficulty)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                Spacer()
                if sequenceName == skill.name {
                    Image(systemName: "checkmark")
                        .foregroundColor(.blue)
                }
            }
        }
    }
    
    private func loadAllStuntSkills() async {
        await MainActor.run {
            isLoadingSkills = true
        }
        
        // Load skills from all levels (1-6) in parallel
        let levels = Array(1...6)
        var allSkills: [OfficialSkill] = []
        var errors: [Error] = []
        
        await withTaskGroup(of: Result<[OfficialSkill], Error>.self) { group in
            for level in levels {
                group.addTask {
                    await withCheckedContinuation { continuation in
                        OfficialSkillsData.shared.getSkillsForLevel(level) { result in
                            continuation.resume(returning: result)
                        }
                    }
                }
            }
            
            for await result in group {
                switch result {
                case .success(let skills):
                    allSkills.append(contentsOf: skills)
                case .failure(let error):
                    errors.append(error)
                }
            }
        }
        
        await MainActor.run {
            // Filter to stunt skills only and sort
            self.allStuntSkills = allSkills.filter { skill in
                skill.category.hasPrefix("Stunts") || skill.category == "Stunts"
            }
            .sorted { skill1, skill2 in
                // Sort by level first, then by name
                if skill1.level != skill2.level {
                    return skill1.level < skill2.level
                }
                return skill1.name < skill2.name
            }
            
            if !errors.isEmpty {
                print("Some errors loading skills: \(errors)")
            }
            
            self.isLoadingSkills = false
        }
    }

    private func createSequence() {
        guard !sequenceName.isEmpty else {
            errorMessage = "Please enter a valid sequence name."
            return
        }

        // Pass back the new sequence name and the section it belongs to
        onComplete(sequenceName, selectedSectionName)
        dismiss()
    }
}

#if DEBUG
#Preview {
    @MainActor
    func makePreview() -> some View {
        let controller = PersistenceController(inMemory: true)
        let context = controller.container.viewContext
        
        let team = Team(context: context)
        team.id = UUID()
        team.name = "Preview Team"
        team.level = 1
        team.createdDate = Date()
        
        let routine = Routine(context: context)
        routine.id = UUID()
        routine.createdDate = Date()
        routine.team = team
        
        // Create some sample skills
        for i in 1...4 {
            let skill = Skill(context: context)
            skill.id = UUID()
            skill.name = "Skill \(i)"
            skill.difficulty = "Level 1"
            skill.sectionName = "Stunts"
            skill.sectionOrder = Int16(i)
            skill.routine = routine
        }
        
        _ = try? context.save()

        return AddSequenceView(routine: routine) { seqName, secName in
            Logger.ui("Sequence '\(seqName)' created in section '\(secName)'", level: .debug)
        }
        .environment(\.managedObjectContext, context)
    }
    return makePreview()
}
#endif