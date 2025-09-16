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
    @FetchRequest private var sections: FetchedResults<Section>
    
    // Use computed property to get all skills from all sections
    private var skills: [Skill] {
        var allSkills: [Skill] = []
        for section in sections {
            // Add safety check to prevent NSMapGet NULL error
            guard !section.isFault else { 
                print("⚠️ Skipping faulted section in skills computation")
                continue 
            }
            
            if let sectionSkills = section.skills?.allObjects as? [Skill] {
                allSkills.append(contentsOf: sectionSkills)
            }
        }
        return allSkills.sorted { ($0.name ?? "") < ($1.name ?? "") }
    }
    
    // Computed property to get the team's routine
    private var teamRoutine: Routine? {
        guard let currentTeam = getWorkingTeam() else {
            print("⚠️ Could not get working team object, cannot access routine")
            return nil
        }
        
        return currentTeam.routine
    }
    
    // Computed property to get a properly loaded team object
    private var loadedTeam: Team {
        if team.isFault {
            print("⚠️ Team is faulted, attempting to refresh...")
            viewContext.refresh(team, mergeChanges: true)
            
            // If still faulted after refresh, try to fetch fresh from context
            if team.isFault {
                print("⚠️ Team still faulted after refresh, fetching fresh from context...")
                do {
                    let request = NSFetchRequest<Team>(entityName: "Team")
                    // Use the team's ID attribute instead of objectID
                    if let teamId = team.id {
                        request.predicate = NSPredicate(format: "id == %@", teamId as CVarArg)
                        request.fetchLimit = 1
                        if let freshTeam = try viewContext.fetch(request).first {
                            print("✅ Successfully fetched fresh team object by ID")
                            return freshTeam
                        }
                    }
                } catch {
                    print("⚠️ Error fetching fresh team by ID: \(error)")
                }
            }
        }
        return team
    }
    
    // Manual refresh function
    private func refreshData() {
        viewContext.refreshAllObjects()
        // Add safety check to prevent NSMapGet NULL error
        guard !team.isFault else { return }
        viewContext.refresh(team, mergeChanges: true)
    }
    
    // Ensure all Core Data objects are properly loaded
    private func ensureObjectsLoaded() {
        // Refresh the team object
        if team.isFault {
            print("⚠️ Refreshing faulted team object...")
            viewContext.refresh(team, mergeChanges: true)
        }
        
        // Refresh all sections
        for section in sections {
            if section.isFault {
                print("⚠️ Refreshing faulted section object...")
                viewContext.refresh(section, mergeChanges: true)
            }
        }
    }
    
    // Get a working team object, fetching fresh if needed
    private func getWorkingTeam() -> Team? {
        let currentTeam = loadedTeam
        
        // If still faulted, try a different approach
        if currentTeam.isFault {
            print("⚠️ Team still faulted, trying alternative approach...")
            
            // Try to fetch by ID first
            if let teamId = team.id {
                do {
                    let request = NSFetchRequest<Team>(entityName: "Team")
                    request.predicate = NSPredicate(format: "id == %@", teamId as CVarArg)
                    request.fetchLimit = 1
                    if let freshTeam = try viewContext.fetch(request).first {
                        print("✅ Successfully fetched team by ID")
                        return freshTeam
                    }
                } catch {
                    print("⚠️ Error fetching team by ID: \(error)")
                }
            }
            
            // Try to fetch by name as a last resort
            do {
                let request = NSFetchRequest<Team>(entityName: "Team")
                request.predicate = NSPredicate(format: "name == %@", team.name ?? "")
                request.fetchLimit = 1
                if let freshTeam = try viewContext.fetch(request).first {
                    print("✅ Successfully fetched team by name")
                    return freshTeam
                }
            } catch {
                print("⚠️ Error fetching team by name: \(error)")
            }
            
            return nil
        }
        
        return currentTeam
    }
    
    // Debug Core Data context state
    private func debugCoreDataState() {
        print("🔍 Core Data Debug Info:")
        print("  - Team objectID: \(team.objectID)")
        print("  - Team isFault: \(team.isFault)")
        print("  - Team isDeleted: \(team.isDeleted)")
        print("  - Team isTemporaryID: \(team.objectID.isTemporaryID)")
        print("  - Context: \(viewContext)")
        print("  - Context hasChanges: \(viewContext.hasChanges)")
        print("  - Context registeredObjects count: \(viewContext.registeredObjects.count)")
        
        // Check if team is in the context
        if viewContext.registeredObjects.contains(team) {
            print("  - Team is registered in context")
        } else {
            print("  - ⚠️ Team is NOT registered in context")
        }
    }
    
    init(team: Team) {
        self.team = team
        // Fetch sections for this team's routine
        // Add safety check to ensure team is not faulted
        if team.isFault {
            print("⚠️ Warning: Team is faulted during RoutineListView initialization")
        }
        
        // Use team.objectID to ensure we're referencing the correct object
        self._sections = FetchRequest<Section>(
            sortDescriptors: [NSSortDescriptor(key: "order", ascending: true)],
            predicate: NSPredicate(format: "routine.team == %@", team)
        )
    }
    
    var body: some View {
        VStack {
            if getWorkingTeam() == nil {
                teamLoadErrorView
            } else if teamRoutine != nil {
                routineOverviewView
            } else {
                noRoutineView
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
            if let routine = teamRoutine {
                EditRoutineSheetView(routine: routine)
            }
        }
        .sheet(isPresented: $showingScoring) {
            RoutineScoringView(team: team)
        }
        .onAppear {
            // Debug Core Data context state
            debugCoreDataState()
            
            // Ensure all Core Data objects are properly loaded
            ensureObjectsLoaded()
        }
        .refreshable {
            refreshData()
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSManagedObjectContextDidSave)) { _ in
            // Refresh when Core Data saves occur
            viewContext.refreshAllObjects()
        }
    }
    
    // MARK: - View Components
    
    private var routineOverviewView: some View {
        ScrollView {
            VStack(spacing: 16) {
                routineHeaderView
                sectionsOverviewView
            }
            .padding(.vertical)
        }
    }
    
    private var routineHeaderView: some View {
        VStack(spacing: 16) {
            // Header with stats
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Routine Overview")
                        .font(.title2)
                        .fontWeight(.bold)
                    
                    Text("\(sections.count) sections • \(skills.count) skills")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    
                    // Debug information
                    if ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1" {
                        Text("Debug: Team has routine: \(team.routine != nil ? "Yes" : "No")")
                            .font(.caption)
                            .foregroundColor(.orange)
                    }
                }
                
                Spacer()
            }
            
            // Action buttons - separated and more spaced out
            HStack(spacing: 16) {
                NavigationLink(destination: RoutineOverviewView(team: team)) {
                    HStack(spacing: 8) {
                        Image(systemName: "list.bullet.rectangle.portrait")
                        Text("Full Overview")
                    }
                    .font(.subheadline)
                    .fontWeight(.medium)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.regular)
                
                Button(action: {
                    showingScoring = true
                }) {
                    HStack(spacing: 8) {
                        Image(systemName: "chart.bar.fill")
                        Text("View Scoring")
                    }
                    .font(.subheadline)
                    .fontWeight(.medium)
                }
                .buttonStyle(.bordered)
                .controlSize(.regular)
                
                Spacer()
                
                Button(action: {
                    showingEditRoutine = true
                }) {
                    HStack(spacing: 8) {
                        Image(systemName: "pencil")
                        Text("Edit Routine")
                    }
                    .font(.subheadline)
                    .fontWeight(.medium)
                }
                .buttonStyle(.bordered)
                .controlSize(.regular)
                
                Button(action: {
                    if let routine = teamRoutine {
                        routineViewModel.deleteRoutine(routine)
                    }
                }) {
                    Image(systemName: "trash")
                        .font(.subheadline)
                }
                .buttonStyle(.bordered)
                .foregroundColor(.red)
                .controlSize(.regular)
            }
        }
        .padding(.horizontal)
    }
    
    
    private var sectionsOverviewView: some View {
        Group {
            if sections.isEmpty {
                emptySectionsView
            } else {
                sectionsListView
            }
        }
    }
    
    private var emptySectionsView: some View {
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
        .background(Color.gray.opacity(0.1))
        .cornerRadius(12)
        .padding(.horizontal)
    }
    
    private var sectionsListView: some View {
        VStack(spacing: 12) {
            // Bird's eye view header
            HStack {
                Text("Sections Overview")
                    .font(.headline)
                    .fontWeight(.semibold)
                
                Spacer()
                
                Text("\(sections.count) sections")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.gray.opacity(0.2))
                    .cornerRadius(8)
            }
            .padding(.horizontal)
            
            // Sections grid for bird's eye view
            LazyVGrid(columns: [
                GridItem(.flexible()),
                GridItem(.flexible())
            ], spacing: 12) {
                ForEach(Array(sections), id: \.objectID) { section in
                    NavigationLink(destination: SectionDetailView(section: section)) {
                        SectionCardView(section: section)
                    }
                    .buttonStyle(PlainButtonStyle())
                }
            }
            .padding(.horizontal)
        }
    }
    
    private var noRoutineView: some View {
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
    
    private var teamLoadErrorView: some View {
        VStack(spacing: 24) {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 64))
                .foregroundColor(.orange)

            VStack(spacing: 8) {
                Text("Unable to load team data")
                    .font(.title2)
                    .fontWeight(.semibold)
                    .foregroundColor(.primary)

                Text("There was an issue loading the team information. Please try refreshing or restarting the app.")
                    .font(.body)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }

            Button(action: {
                ensureObjectsLoaded()
                refreshData()
            }) {
                Label("Retry", systemImage: "arrow.clockwise")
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

struct SectionCardView: View {
    let section: Section
    
    // Use computed property to get section skills dynamically
    private var sectionSkills: [Skill] {
        // Add safety check to prevent NSMapGet NULL error
        guard !section.isFault else { 
            print("⚠️ Section is faulted, cannot access skills")
            return [] 
        }
        
        guard let skillsSet = section.skills?.allObjects as? [Skill] else { return [] }
        return skillsSet.sorted { ($0.name ?? "") < ($1.name ?? "") }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Section header
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(section.name ?? "Unnamed Section")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .lineLimit(1)
                    
                    Text("\(sectionSkills.count) skills")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                Image(systemName: "chevron.right")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
            
            // Skills preview
            if !sectionSkills.isEmpty {
                LazyVGrid(columns: [
                    GridItem(.flexible()),
                    GridItem(.flexible())
                ], spacing: 4) {
                    ForEach(Array(sectionSkills.prefix(4)), id: \.objectID) { skill in
                        SkillChipView(skill: skill)
                    }
                    
                    if sectionSkills.count > 4 {
                        Text("+\(sectionSkills.count - 4)")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.gray.opacity(0.2))
                            .cornerRadius(6)
                    }
                }
            } else {
                Text("No skills")
                    .font(.caption2)
                    .foregroundColor(.secondary)
                    .italic()
            }
        }
        .padding(12)
        .background(Color(UIColor.systemGray6))
        .cornerRadius(10)
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(Color.gray.opacity(0.3), lineWidth: 0.5)
        )
    }
}

struct SectionBlockView: View {
    let section: Section
    
    // Use computed property to get section skills dynamically
    private var sectionSkills: [Skill] {
        // Add safety check to prevent NSMapGet NULL error
        guard !section.isFault else { 
            print("⚠️ Section is faulted, cannot access skills")
            return [] 
        }
        
        guard let skillsSet = section.skills?.allObjects as? [Skill] else { return [] }
        return skillsSet.sorted { ($0.name ?? "") < ($1.name ?? "") }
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
        .background(Color.white)
        .cornerRadius(8)
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color.gray.opacity(0.3), lineWidth: 0.5)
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
    let context = NSManagedObjectContext(concurrencyType: .mainQueueConcurrencyType)
    let team = Team(context: context)
    team.id = UUID()
    team.name = "Sample Team"
    team.createdDate = Date()
    
    return RoutineListView(team: team)
}
