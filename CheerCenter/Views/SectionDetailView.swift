import SwiftUI
import CoreData

struct SectionDetailView: View {
    let section: Section
    @StateObject private var skillViewModel = SkillViewModel()
    @StateObject private var stuntGroupViewModel = StuntGroupViewModel()
    
    private enum ActiveSheet: Identifiable {
        case editSection
        case bulkAdd
        case manageStuntGroups
        case assignSkill(Skill)
        case editSkill(Skill)
        
        var id: String {
            switch self {
            case .editSection: return "editSection"
            case .bulkAdd: return "bulkAdd"
            case .manageStuntGroups: return "manageStuntGroups"
            case .assignSkill(let skill): return "assignSkill_\(skill.objectID.uriRepresentation().absoluteString)"
            case .editSkill(let skill): return "editSkill_\(skill.objectID.uriRepresentation().absoluteString)"
            }
        }
    }
    
    @State private var activeSheet: ActiveSheet?
    @State private var showingAddSkillSheet = false
    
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

                    HStack(spacing: 16) {
                        Button(action: {
                            showingAddSkillSheet = true
                        }) {
                            Label("Add Skill", systemImage: "plus")
                                .font(.headline)
                                .padding(.horizontal, 20)
                                .padding(.vertical, 10)
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.regular)

                        Button(action: {
                            activeSheet = .bulkAdd
                        }) {
                            Label("Bulk Add", systemImage: "plus.square.on.square")
                                .font(.headline)
                                .padding(.horizontal, 20)
                                .padding(.vertical, 10)
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.regular)
                    }
                }
                .padding(.vertical, 48)
                .padding(.horizontal)
            } else {
                List {
                    ForEach(skills, id: \.objectID) { skill in
                        HStack {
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
                            
                            HStack(spacing: 8) {
                                Button("Edit") {
                                    activeSheet = .editSkill(skill)
                                }
                                .buttonStyle(.bordered)
                                .controlSize(.small)
                                
                                Button("Assign") {
                                    activeSheet = .assignSkill(skill)
                                }
                                .buttonStyle(.bordered)
                                .controlSize(.small)
                            }
                        }
                        .padding(.vertical, 4)
                        .contentShape(Rectangle())
                        .onTapGesture {
                            activeSheet = .assignSkill(skill)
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
                    Button("Add Skill") {
                        showingAddSkillSheet = true
                    }
                }
            }
        }
        .fullScreenCover(isPresented: $showingAddSkillSheet) {
            AddSkillView(section: section)
                .environmentObject(skillViewModel)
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
            case .assignSkill(let skill):
                SkillAssignmentView(skill: skill)
                    .environmentObject(skillViewModel)
                    .environmentObject(stuntGroupViewModel)
            case .editSkill(let skill):
                EditSkillView(skill: skill)
                    .environmentObject(skillViewModel)
            }
        }
    }
    
    private func deleteSkills(offsets: IndexSet) {
        for index in offsets {
            let skill = skills[index]
            skillViewModel.deleteSkill(skill)
        }
    }
    
    private func getAssignmentText(for skill: Skill) -> String {
        let isStuntSkill = skillViewModel.isStuntSkill(skill.name ?? "")
        
        if isStuntSkill {
            if let stuntGroup = skill.stuntGroup {
                return "1 stunt group (\(stuntGroup.name ?? ""))"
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
    SectionDetailView(section: {
        let context = PersistenceController.shared.container.viewContext
        let section = Section(context: context)
        section.id = UUID()
        section.name = "Opening"
        section.order = 0
        return section
    }())
}

