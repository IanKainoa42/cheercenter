import SwiftUI
import CoreData

struct RoutineListView: View {
    let team: Team
    @StateObject private var routineViewModel = RoutineViewModel()
    @State private var showingEditRoutine = false
    @State private var showingScoring = false
    
    @FetchRequest private var sections: FetchedResults<Section>
    @FetchRequest private var skills: FetchedResults<Skill>
    
    init(team: Team) {
        self.team = team
        self._sections = FetchRequest<Section>(
            sortDescriptors: [NSSortDescriptor(key: "order", ascending: true)],
            predicate: NSPredicate(format: "routine.team == %@", team),
            animation: .default
        )
        self._skills = FetchRequest<Skill>(
            sortDescriptors: [NSSortDescriptor(key: "name", ascending: true)],
            predicate: NSPredicate(format: "section.routine.team == %@", team),
            animation: .default
        )
    }
    
    var body: some View {
        VStack {
            if let routine = team.routine {
                // Team has a routine - show overview
                ScrollView {
                    VStack(spacing: 16) {
                        // Routine Header
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Routine Overview")
                                    .font(.title2)
                                    .fontWeight(.bold)
                                
                                Text("\(sections.count) sections • \(skills.count) skills")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                            }
                            
                            Spacer()
                            
                            HStack(spacing: 12) {
                                Button("View Scoring") {
                                    showingScoring = true
                                }
                                .buttonStyle(.borderedProminent)
                                
                                Menu {
                                    Button("Edit Routine") {
                                        showingEditRoutine = true
                                    }
                                    
                                    Button("Delete Routine", role: .destructive) {
                                        routineViewModel.deleteRoutine(routine)
                                    }
                                } label: {
                                    Image(systemName: "ellipsis.circle")
                                        .font(.title2)
                                }
                            }
                        }
                        .padding(.horizontal)
                        
                        // Sections Overview
                        if sections.isEmpty {
                            VStack(spacing: 12) {
                                Image(systemName: "list.bullet.rectangle")
                                    .font(.system(size: 40))
                                    .foregroundColor(.secondary)
                                
                                Text("No sections yet")
                                    .font(.headline)
                                    .foregroundColor(.secondary)
                                
                                Text("Add sections to build your routine")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            .padding()
                            .frame(maxWidth: .infinity)
                            .background(Color(.systemGray6))
                            .cornerRadius(12)
                            .padding(.horizontal)
                        } else {
                            List {
                                ForEach(sections, id: \.objectID) { section in
                                    NavigationLink(destination: SectionDetailView(section: section)) {
                                        SectionBlockView(section: section)
                                    }
                                    .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                                    .listRowSeparator(.hidden)
                                }
                                .onMove { source, destination in
                                    if let routine = team.routine {
                                        routineViewModel.reorderSections(from: source, to: destination, in: routine)
                                    }
                                }
                            }
                            .listStyle(PlainListStyle())
                            .scrollContentBackground(.hidden)
                        }
                    }
                    .padding(.vertical)
                }
            } else {
                // No routine - show create option
                VStack(spacing: 20) {
                    Image(systemName: "list.bullet.rectangle")
                        .font(.system(size: 60))
                        .foregroundColor(.secondary)
                    
                    Text("No routine yet")
                        .font(.title2)
                        .foregroundColor(.secondary)
                    
                    Text("Create your team's routine to start building")
                        .font(.body)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                    
                    Button("Create Routine") {
                        routineViewModel.showingAddRoutine = true
                    }
                    .buttonStyle(.borderedProminent)
                }
                .padding()
            }
        }
        .navigationTitle("Routine")
        .sheet(isPresented: $routineViewModel.showingAddRoutine) {
            AddRoutineView(team: team)
                .environmentObject(routineViewModel)
        }
        .sheet(isPresented: $showingEditRoutine) {
            if let routine = team.routine {
                EditRoutineSheetView(routine: routine)
            }
        }
        .sheet(isPresented: $showingScoring) {
            RoutineScoringView(team: team)
        }
    }
}

struct SectionBlockView: View {
    let section: Section
    @FetchRequest private var sectionSkills: FetchedResults<Skill>
    
    init(section: Section) {
        self.section = section
        self._sectionSkills = FetchRequest<Skill>(
            sortDescriptors: [NSSortDescriptor(key: "name", ascending: true)],
            predicate: NSPredicate(format: "section == %@", section),
            animation: .default
        )
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(section.name ?? "Unnamed Section")
                        .font(.headline)
                        .fontWeight(.semibold)
                    
                    Text("\(sectionSkills.count) skills")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            if !sectionSkills.isEmpty {
                LazyVGrid(columns: [
                    GridItem(.flexible()),
                    GridItem(.flexible()),
                    GridItem(.flexible())
                ], spacing: 8) {
                    ForEach(Array(sectionSkills.prefix(6)), id: \.objectID) { skill in
                        SkillChipView(skill: skill)
                    }
                    
                    if sectionSkills.count > 6 {
                        Text("+\(sectionSkills.count - 6) more")
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color(.systemGray5))
                            .cornerRadius(8)
                    }
                }
            } else {
                Text("No skills added yet")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .italic()
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
}

struct SkillChipView: View {
    let skill: Skill
    
    var body: some View {
        HStack(spacing: 4) {
            Text(skill.name ?? "Unnamed")
                .font(.caption)
                .lineLimit(1)
            
            Circle()
                .fill(difficultyColor(skill.difficulty ?? "Unknown"))
                .frame(width: 6, height: 6)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(Color(.systemBackground))
        .cornerRadius(8)
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color(.systemGray4), lineWidth: 0.5)
        )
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
    let context = PersistenceController.shared.container.viewContext
    let team = Team(context: context)
    team.id = UUID()
    team.name = "Sample Team"
    team.createdDate = Date()
    
    return RoutineListView(team: team)
}
