import CoreData
import SwiftUI

struct AddSequenceView: View {
    let routine: Routine
    let onComplete: (String, String) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var sequenceName = ""
    @State private var selectedSectionName: String = "Stunts"
    @State private var sectionNames: [String] = ["Stunts"]
    @State private var errorMessage: String?
    @State private var allStuntSkills: [OfficialSkill] = []
    @State private var isLoadingSkills = true
    
    // Common quick options that aren't necessarily in official skills
    private let commonQuickOptions = [
        "Coed Elite", "Coed Max", "Coed 2-man", "Elite", "Max", "Open Coed"
    ]

    init(routine: Routine, onComplete: @escaping (String, String) -> Void) {
        self.routine = routine
        self.onComplete = onComplete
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
                        ProgressView("Loading Level \(Int(routine.team?.level ?? 1)) Stunt Skills...")
                    }
                } else if !allStuntSkills.isEmpty {
                    SwiftUI.Section("Level \(Int(routine.team?.level ?? 1)) Stunt Suggestions") {
                        ForEach(allStuntSkills, id: \.id) { skill in
                            skillRow(skill)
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
            .scrollDismissesKeyboard(.interactively)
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
                await loadSectionNames()
                await loadStuntSkillsForTeamLevel()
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
    
    private func loadSectionNames() async {
        guard let context = routine.managedObjectContext else { return }
        
        // Perform Core Data work - view context is thread-safe for reads on main thread
        let sectionNames = await MainActor.run {
            let skillService = SkillManagementService(context: context)
            return skillService.getSectionNames(for: routine)
        }
        
        await MainActor.run {
            self.sectionNames = sectionNames.isEmpty ? ["Stunts"] : sectionNames
            if self.selectedSectionName == "Stunts" && !sectionNames.isEmpty {
                self.selectedSectionName = sectionNames.first ?? "Stunts"
            }
        }
    }
    
    private func loadStuntSkillsForTeamLevel() async {
        await MainActor.run {
            isLoadingSkills = true
            errorMessage = nil
        }

        guard let team = routine.team else {
            await MainActor.run {
                errorMessage = "Team not found for this routine."
                isLoadingSkills = false
            }
            return
        }

        let teamLevel = Int(team.level)

        await withCheckedContinuation { continuation in
            OfficialSkillsData.shared.getSkillsForLevel(teamLevel) { result in
                Task { @MainActor in
                    switch result {
                    case .success(let skills):
                        self.allStuntSkills = skills.filter { $0.category.hasPrefix("Stunts") || $0.category == "Stunts" }.sorted { $0.name < $1.name }
                    case .failure(let error):
                        self.errorMessage = "Failed to load skills: \(error.localizedDescription)"
                    }
                    self.isLoadingSkills = false
                    continuation.resume()
                }
            }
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
            AppLogger.ui("Sequence '\(seqName)' created in section '\(secName)'", level: .debug)
        }
        .environment(\.managedObjectContext, context)
    }
    return makePreview()
}
#endif