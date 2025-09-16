import SwiftUI
import CoreData
// import UIKit not required for SwiftUI-only view

struct SectionDetailView: View {
    let section: Section
    @StateObject private var skillViewModel = SkillViewModel()
    @StateObject private var stuntGroupViewModel = StuntGroupViewModel()
    @Environment(\.managedObjectContext) private var viewContext
    
    private enum ActiveSheet: Identifiable {
        case editSection
        case bulkAdd
        case manageStuntGroups
        case assignMultipleSkills([Skill])
        case editSkill(Skill)
        
        var id: String {
            switch self {
            case .editSection: return "editSection"
            case .bulkAdd: return "bulkAdd"
            case .manageStuntGroups: return "manageStuntGroups"
            case .assignMultipleSkills(let skills): return "assignMultipleSkills_\(skills.count)"
            case .editSkill(let skill): return "editSkill_\(skill.objectID.uriRepresentation().absoluteString)"
            }
        }
    }
    
    @State private var activeSheet: ActiveSheet?
    @State private var isSelectionMode = false
    @State private var selectedSkills: Set<NSManagedObjectID> = []
    
    @FetchRequest private var skills: FetchedResults<Skill>
    
    init(section: Section) {
        self.section = section
        self._skills = FetchRequest<Skill>(
            sortDescriptors: [NSSortDescriptor(keyPath: \Skill.name, ascending: true)],
            predicate: NSPredicate(format: "section == %@", section)
        )
    }
    
    var body: some View {
        VStack {
            // Jump slots editor for Jumps section
            if (section.name ?? "").lowercased().contains("jump") {
                JumpSlotsEditor(section: section)
                    .environmentObject(skillViewModel)
                    .padding(.vertical, 8)
            }
            
            if skills.isEmpty {
                VStack(spacing: 24) {
                    Image(systemName: "star")
                        .font(.system(size: 64))
                        .foregroundColor(.secondary.opacity(0.7))

                    VStack(spacing: 8) {
                        Text("No skills yet")
                            .font(.title2)
                            .fontWeight(.semibold)
                            .foregroundColor(.primary)

                        Text("Add official skills to build your routine section")
                            .font(.body)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 32)
                    }

                    Button(action: {
                        activeSheet = .bulkAdd
                    }) {
                        Label("Add Skills", systemImage: "plus.square.on.square")
                            .font(.headline)
                            .padding(.horizontal, 20)
                            .padding(.vertical, 10)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.regular)
                }
                .padding(.vertical, 48)
                .padding(.horizontal)
            } else {
                List {
                    ForEach(skills, id: \.objectID) { skill in
                        HStack {
                            if isSelectionMode {
                                Button(action: {
                                    toggleSkillSelection(skill)
                                }) {
                                    Image(systemName: selectedSkills.contains(skill.objectID) ? "checkmark.circle.fill" : "circle")
                                        .foregroundColor(selectedSkills.contains(skill.objectID) ? .blue : .gray)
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
                            
                            if !isSelectionMode {
                                Button("Edit") {
                                    activeSheet = .editSkill(skill)
                                }
                                .buttonStyle(.bordered)
                                .controlSize(.small)
                            }
                        }
                        .padding(.vertical, 4)
                        .contentShape(Rectangle())
                        .onTapGesture {
                            if isSelectionMode {
                                toggleSkillSelection(skill)
                            } else {
                                // Default to multi-select mode for skill assignment
                                selectedSkills.insert(skill.objectID)
                                isSelectionMode = true
                            }
                        }
                    }
                    .onDelete(perform: deleteSkills)
                }
            }
        }
        .navigationTitle(section.name ?? "Section")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Menu {
                    Button("Add All Official Skills") {
                        skillViewModel.addAllOfficialSkills(to: section)
                    }
                    .disabled(!skills.isEmpty)
                    
                    Button("Bulk Add Skills") {
                        activeSheet = .bulkAdd
                    }
                    
                    Divider()
                    
                    Button("Manage Stunt Groups") {
                        activeSheet = .manageStuntGroups
                    }
                    
                    Button("Edit Section") {
                        activeSheet = .editSection
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
            ToolbarItem(placement: .navigationBarTrailing) {
                if !skills.isEmpty {
                    if isSelectionMode {
                        HStack {
                            Button("Cancel") {
                                isSelectionMode = false
                                selectedSkills.removeAll()
                            }
                            
                            Button("Assign (\(selectedSkills.count))") {
                                let skillsToAssign = selectedSkills.compactMap { skillID in
                                    viewContext.object(with: skillID) as? Skill
                                }
                                activeSheet = .assignMultipleSkills(skillsToAssign)
                            }
                            .disabled(selectedSkills.isEmpty)
                            .buttonStyle(.borderedProminent)
                        }
                    } else {
                        HStack {
                            Button("Select") {
                                isSelectionMode = true
                            }
                            
                            Button("Add Skills") {
                                activeSheet = .bulkAdd
                            }
                        }
                    }
                }
            }
        }
        .sheet(item: $activeSheet) { sheet in
            switch sheet {
            case .editSection:
                EditSectionView(section: section)
            case .bulkAdd:
                BulkAddSkillsView(section: section)
                    .environmentObject(skillViewModel)
            case .manageStuntGroups:
                if let team = section.routine?.team {
                    StuntGroupManagementView(team: team)
                        .environmentObject(stuntGroupViewModel)
                }
            case .assignMultipleSkills(let skills):
                MultiSkillAssignmentView(skills: skills)
                    .environmentObject(skillViewModel)
                    .environmentObject(stuntGroupViewModel)
                    .onDisappear {
                        // Reset selection mode when assignment is complete
                        isSelectionMode = false
                        selectedSkills.removeAll()
                    }
            case .editSkill(let skill):
                EditSkillView(skill: skill)
                    .environmentObject(skillViewModel)
            }
        }
    }
    
    private func deleteSkills(offsets: IndexSet) {
        for index in offsets {
            let skill = skills[index]
            skillViewModel.deleteSkill(skill, context: viewContext)
        }
    }
    
    private func toggleSkillSelection(_ skill: Skill) {
        if selectedSkills.contains(skill.objectID) {
            selectedSkills.remove(skill.objectID)
        } else {
            selectedSkills.insert(skill.objectID)
        }
    }
    
    private func getAssignmentText(for skill: Skill) -> String {
        let isStuntSkill = skillViewModel.isStuntSkill(skill.name ?? "")
        let isTossSkill = skillViewModel.isTossSkill(skill.name ?? "")
        
        if isStuntSkill || isTossSkill {
            if let stuntGroup = skill.stuntGroup {
                let groupType = isStuntSkill ? "stunt group" : "toss group"
                return "1 \(groupType) (\(stuntGroup.name ?? ""))"
            } else {
                let athleteCount = skill.athletes?.count ?? 0
                if athleteCount > 0 {
                    return "\(athleteCount) athlete\(athleteCount == 1 ? "" : "s")"
                }
                return "No assignments"
            }
        } else {
            let athleteCount = skill.athletes?.count ?? 0
            return "\(athleteCount) athlete\(athleteCount == 1 ? "" : "s")"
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

// MARK: - Jump Slots Editor
struct JumpSlotsEditor: View {
    let section: Section
    @EnvironmentObject var skillViewModel: SkillViewModel
    @Environment(\.managedObjectContext) private var viewContext
    
    @State private var slot1: JumpOption = .toeTouch
    @State private var slot2: JumpOption = .pike
    @State private var slot3: JumpOption = .frontHurdlerLeft
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Jump Slots")
                .font(.headline)
            
            HStack {
                JumpPicker(title: "1", selection: $slot1)
                JumpPicker(title: "2", selection: $slot2)
                JumpPicker(title: "3", selection: $slot3)
            }
            
            HStack {
                Button("Save Jumps") {
                    saveSelectedJumps()
                }
                .buttonStyle(.borderedProminent)
                
                Button("Clear Jumps") {
                    clearExistingJumps()
                }
                .buttonStyle(.bordered)
            }
        }
        .padding()
        .background(Color.gray.opacity(0.12))
        .cornerRadius(10)
    }
    
    private func saveSelectedJumps() {
        clearExistingJumps()
        let jumps = [slot1, slot2, slot3]
        for jump in jumps {
            skillViewModel.addSkill(to: section, name: jump.displayName, difficulty: "Advanced Level Appropriate", context: viewContext)
        }
    }
    
    private func clearExistingJumps() {
        // Remove existing jump skills from this section
        if let skills = section.skills as? Set<Skill> {
            let jumpNames = Set(JumpOption.allCases.map { $0.displayName.uppercased() })
            for skill in skills where (skill.name?.uppercased()).map({ jumpNames.contains($0) }) ?? false {
                skillViewModel.deleteSkill(skill, context: viewContext)
            }
        }
    }
}

private enum JumpOption: String, CaseIterable, Identifiable {
    case toeTouch
    case pike
    case frontHurdlerLeft
    case frontHurdlerRight
    
    var id: String { rawValue }
    
    var displayName: String {
        switch self {
        case .toeTouch: return "Toe Touch"
        case .pike: return "Pike Jump"
        case .frontHurdlerLeft: return "Front Hurdler (L)"
        case .frontHurdlerRight: return "Front Hurdler (R)"
        }
    }
}

private struct JumpPicker: View {
    let title: String
    @Binding var selection: JumpOption
    
    var body: some View {
        VStack(alignment: .leading) {
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
            Picker(title, selection: $selection) {
                ForEach(JumpOption.allCases) { opt in
                    Text(opt.displayName).tag(opt)
                }
            }
            .pickerStyle(.menu)
        }
        .frame(maxWidth: .infinity)
    }
}

#Preview {
    SectionDetailView(section: {
        let context = PersistenceController.shared.container.viewContext
        let section = Section(context: context)
        section.id = UUID()
        section.name = "Opening"
        section.order = 0
        return section
    }())
}