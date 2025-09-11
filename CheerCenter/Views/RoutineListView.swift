import SwiftUI
import CoreData
import Foundation
#if canImport(UIKit)
import UIKit
#endif

struct RoutineListView: View {
    let team: Team
    @StateObject private var routineViewModel = RoutineViewModel()
    @State private var showingEditRoutine = false
    @State private var showingScoring = false
    
    @Environment(\.managedObjectContext) private var viewContext
    
    // Use @FetchRequest to get sections dynamically
    @FetchRequest private var sections: FetchedResults<CheerCenter.Section>
    
    // Use computed property to get all skills from all sections
    private var skills: [Skill] {
        var allSkills: [Skill] = []
        for section in sections {
            if let sectionSkills = section.skills {
                let skillsArray = sectionSkills.allObjects.compactMap { $0 as? Skill }
                allSkills.append(contentsOf: skillsArray)
            }
        }
        return allSkills.sorted { ($0.name ?? "") < ($1.name ?? "") }
    }
    
    init(team: Team) {
        self.team = team
        // Fetch sections for this team's routine
        self._sections = FetchRequest<CheerCenter.Section>(
            sortDescriptors: [NSSortDescriptor(keyPath: \CheerCenter.Section.order, ascending: true)],
            predicate: NSPredicate(format: "routine.team == %@", team)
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
                            .background(Color(UIColor.systemGray6))
                            .cornerRadius(12)
                            .padding(.horizontal)
                        } else {
                            List {
                                ForEach(Array(sections), id: \.objectID) { section in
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
                VStack(spacing: 24) {
                    Image(systemName: "list.bullet.rectangle")
                        .font(.system(size: 64))
                        .foregroundColor(.secondary.opacity(0.7))

                    VStack(spacing: 8) {
                        Text("No routine yet")
                            .font(.title2)
                            .fontWeight(.semibold)
                            .foregroundColor(.primary)

                        Text("Create your team's routine to organize skills and sections for competitions")
                            .font(.body)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 32)
                    }

                    Button(action: {
                        routineViewModel.showingAddRoutine = true
                    }) {
                        Label("Create Routine", systemImage: "plus")
                            .font(.headline)
                            .padding(.horizontal, 24)
                            .padding(.vertical, 12)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                }
                .padding(.vertical, 48)
                .padding(.horizontal)
            }
        }
        .navigationTitle("Routine")
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                EditButton()
            }
        }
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
    let section: CheerCenter.Section
    
    // Use computed property to get section skills dynamically
    private var sectionSkills: [Skill] {
        guard let skillsSet = section.skills else { return [] }
        
        // Convert NSSet to Array and cast to Skill
        let skillsArray = skillsSet.allObjects.compactMap { $0 as? Skill }
        return skillsArray.sorted { ($0.name ?? "") < ($1.name ?? "") }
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
                            .background(Color(UIColor.systemGray5))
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
        .background(Color(UIColor.systemGray6))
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
        .background(Color(UIColor.systemBackground))
        .cornerRadius(8)
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color(UIColor.systemGray4), lineWidth: 0.5)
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
