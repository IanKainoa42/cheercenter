import SwiftUI
import CoreData
import Foundation

struct AthleteSkillSelectionView: View {
    let athlete: Athlete
    @EnvironmentObject var appState: AppStateManager
    @EnvironmentObject var athleteViewModel: AthleteViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    
    @State private var selectedSkill: OfficialSkill?
    @State private var selectedSection: String = ""
    @State private var availableSections: [String] = []
    @State private var allSkills: [OfficialSkill] = []
    @State private var routineSkills: [OfficialSkill] = []
    @State private var isLoadingSkills = true
    @State private var searchText = ""
    @State private var selectedCategory: NSManagedObject?
    @State private var availableCategories: [NSManagedObject] = []
    @State private var showingStuntGroupAssignment = false
    @State private var createdSkill: Skill?
    @State private var selectedTab: Int = 0
    @State private var showingSaveConfirmation = false
    
    private var teamLevel: Int {
        Int(athlete.team?.level ?? 1)
    }
    
    private var filteredSkills: [OfficialSkill] {
        var filtered = allSkills
        
        if let selectedCategory = selectedCategory,
           let categoryName = selectedCategory.value(forKey: "name") as? String {
            filtered = filtered.filter { skill in
                switch categoryName {
                case "Stunt":
                    return skill.category.hasPrefix("Stunts")
                case "Toss":
                    return skill.category == "Tosses"
                case "Standing Tumbling":
                    return skill.category == "Standing Tumbling"
                case "Running Tumbling":
                    return skill.category == "Running Tumbling"
                case "Jump":
                    return false // Jump skills aren't in official skills data
                case "Pyramid":
                    return false // Pyramid skills aren't in official skills data
                default:
                    return skill.category == categoryName
                }
            }
        }
        
        if !searchText.isEmpty {
            filtered = filtered.filter { $0.name.localizedCaseInsensitiveContains(searchText) }
        }
        
        // Separate routine skills from other skills
        let routineSkillNames = Set(routineSkills.map { $0.name })
        let routineSkillsInFiltered = filtered.filter { routineSkillNames.contains($0.name) }
        let otherSkillsInFiltered = filtered.filter { !routineSkillNames.contains($0.name) }
        
        // Return routine skills first, then other skills
        return routineSkillsInFiltered + otherSkillsInFiltered
    }
    
    private var canAssignSkill: Bool {
        selectedSkill != nil && !selectedSection.isEmpty
    }
    
    private var isStuntOrTossSkill: Bool {
        guard let skill = selectedSkill else { return false }
        return OfficialSkillsData.shared.isStuntSkill(skill.name) || OfficialSkillsData.shared.isTossSkill(skill.name)
    }
    
    private var mainCategories: [String] {
        ["All", "Stunts", "Tosses", "Standing Tumbling", "Running Tumbling", "Jumps", "Pyramid"]
    }
    
    private var skillsForSelectedTab: [OfficialSkill] {
        let categoryName = mainCategories[selectedTab]
        
        if categoryName == "All" {
            return filteredSkills
        }
        
        return filteredSkills.filter { skill in
            switch categoryName {
            case "Stunts":
                return skill.category.hasPrefix("Stunts")
            case "Tosses":
                return skill.category == "Tosses"
            case "Standing Tumbling":
                return skill.category == "Standing Tumbling"
            case "Running Tumbling":
                return skill.category == "Running Tumbling"
            case "Jumps":
                return skill.category == "Jumps"
            case "Pyramid":
                return skill.category == "Pyramid"
            default:
                return true
            }
        }
    }
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Header
                VStack(spacing: 16) {
                    Text("Add Skill to \(AthleteNameFormatter.shortName(for: athlete))")
                        .font(.title2)
                        .fontWeight(.semibold)
                    
                    Text("Level \(teamLevel) Skills")
                        .font(.headline)
                        .foregroundColor(.secondary)
                        .padding(.horizontal)
                    
                    // Section Picker
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Select Section")
                            .font(.headline)
                        
                        Picker("Section", selection: $selectedSection) {
                            Text("Choose section...")
                                .tag("")
                            ForEach(availableSections, id: \.self) { section in
                                Text(section)
                                    .tag(section)
                            }
                        }
                        .pickerStyle(MenuPickerStyle())
                    }
                    .padding(.horizontal)
                    
                    // Search Bar
                    HStack {
                        Image(systemName: "magnifyingglass")
                            .foregroundColor(.secondary)
                        TextField("Search skills...", text: $searchText)
                            .textInputAutocapitalization(.words)
                            .autocorrectionDisabled()
                            .onTapGestureWithHaptic(.light) {
                                // Search bar tapped - haptic feedback provided
                            }
                    }
                    .padding()
                    .background(Color(.systemGray6))
                    .cornerRadius(10)
                    .padding(.horizontal)
                }
                .padding()
                .background(Color(.systemBackground))
                
                Divider()
                
                // Skills List with Tabs
                if isLoadingSkills {
                    VStack(spacing: 16) {
                        ProgressView()
                            .scaleEffect(1.5)
                        Text("Loading skills...")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    VStack(spacing: 0) {
                        // Category Tabs
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 0) {
                                ForEach(Array(mainCategories.enumerated()), id: \.offset) { index, category in
                                    Button(action: {
                                        selectedTab = index
                                    }) {
                                        Text(category)
                                            .font(.subheadline)
                                            .fontWeight(selectedTab == index ? .semibold : .regular)
                                            .foregroundColor(selectedTab == index ? .white : .primary)
                                            .padding(.horizontal, 16)
                                            .padding(.vertical, 8)
                                            .background(
                                                RoundedRectangle(cornerRadius: 8)
                                                    .fill(selectedTab == index ? Color.blue : Color.clear)
                                            )
                                    }
                                    .padding(.horizontal, 2)
                                }
                            }
                            .padding(.horizontal)
                        }
                        .padding(.vertical, 8)
                        .background(Color(.systemGray6))
                        
                        // Skills List for Selected Tab
                        List(skillsForSelectedTab, id: \.id) { skill in
                            SkillRowView(
                                skill: skill,
                                onTap: {
                                    selectedSkill = skill
                                },
                                isSelected: selectedSkill?.name == skill.name && selectedSkill?.difficulty == skill.difficulty,
                                isInRoutine: routineSkills.contains { $0.name == skill.name }
                            )
                            .listRowBackground(
                                (selectedSkill?.name == skill.name && selectedSkill?.difficulty == skill.difficulty)
                                ? Color.blue.opacity(0.1)
                                : Color.clear
                            )
                        }
                        .listStyle(PlainListStyle())
                    }
                }
            }
            .navigationTitle("Add Skill")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
            .safeAreaInset(edge: .bottom) {
                Button(action: {
                    showingSaveConfirmation = true
                }) {
                    HStack {
                        Image(systemName: "plus.circle.fill")
                        Text(isStuntOrTossSkill ? "Assign Stunt Group" : "Assign Skill")
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(canAssignSkill ? Color.green : Color.gray)
                    .foregroundColor(.white)
                    .cornerRadius(12)
                }
                .disabled(!canAssignSkill)
                .padding(.horizontal)
                .padding(.bottom, 8)
                .background(Color(.systemBackground))
            }
            .onAppear {
                loadSkills()
                loadRoutineSkills()
                loadCategories()
                loadSections()
            }
            .alert("Confirm Skill Assignment", isPresented: $showingSaveConfirmation) {
                Button("Cancel", role: .cancel) { }
                Button(isStuntOrTossSkill ? "Assign Stunt Group" : "Assign Skill", role: .destructive) {
                    if isStuntOrTossSkill {
                        createSkillAndShowStuntGroupAssignment()
                    } else {
                        assignSkillToAthlete()
                    }
                }
            } message: {
                if let skill = selectedSkill {
                    Text("Are you sure you want to assign '\(skill.name)' to \(athlete.name ?? "this athlete")?")
                } else {
                    Text("Please select a skill first.")
                }
            }
            .sheet(isPresented: $showingStuntGroupAssignment) {
                if let skill = createdSkill {
                    DynamicStuntPositionView(skill: skill)
                        .environment(\.managedObjectContext, viewContext)
                        .environmentObject(appState.stuntGroupViewModel)
                        .environmentObject(appState.skillViewModel)
                        .onDisappear {
                            // Post notification when stunt group assignment is completed
                            NotificationCenter.default.post(name: .athleteDataChanged, object: nil)
                            dismiss()
                        }
                }
            }
        }
    }
    
    private func loadSkills() {
        OfficialSkillsData.shared.getSkillsForLevel(teamLevel) { skills in
            DispatchQueue.main.async {
                self.allSkills = skills
                self.isLoadingSkills = false
            }
        }
    }
    
    private func loadRoutineSkills() {
        guard let team = athlete.team,
              let routine = team.routine else {
            routineSkills = []
            return
        }
        
        let skillService = SkillManagementService(context: viewContext)
        
        // Get all skills from the routine
        let request: NSFetchRequest<Skill> = NSFetchRequest(entityName: "Skill")
        request.predicate = NSPredicate(format: "routine == %@", routine)
        
        do {
            let skills = try viewContext.fetch(request)
            
            // Convert Core Data skills to OfficialSkill objects for consistency
            let routineSkillNames = Set(skills.compactMap { $0.name })
            
            // Get the official skills that match the routine skills
            OfficialSkillsData.shared.getSkillsForLevel(teamLevel) { officialSkills in
                DispatchQueue.main.async {
                    self.routineSkills = officialSkills.filter { skill in
                        routineSkillNames.contains(skill.name)
                    }
                }
            }
        } catch {
            print("Error loading routine skills: \(error)")
            routineSkills = []
        }
    }
    
    private func loadCategories() {
        availableCategories = CategoryService.shared.getAllCategories()
    }
    
    private func loadSections() {
        // Get sections from the team's routine using SkillManagementService
        guard let team = athlete.team,
              let routine = team.routine else {
            availableSections = []
            return
        }
        
        let skillService = SkillManagementService(context: viewContext)
        availableSections = skillService.getSectionNames(for: routine)
        
        // If no sections exist yet, provide default options
        if availableSections.isEmpty {
            availableSections = ["Opening", "Stunts", "Tumbling", "Pyramid", "Closing"]
        }
    }
    
    private func createSkillAndShowStuntGroupAssignment() {
        guard let skill = selectedSkill,
              !selectedSection.isEmpty else { return }
        
        // Find the routine
        guard let team = athlete.team,
              let routine = team.routine else { return }
        
        // Get the next section order for the selected section
        let skillService = SkillManagementService(context: viewContext)
        let sectionOrder = skillService.getNextSectionOrder(for: routine)
        let categoryName = selectedCategory?.value(forKey: "name") as? String
        
        let createdSkill: Skill?
        if skill.isSequence, let sequenceSkills = skill.sequenceSkills {
            createdSkill = skillService.addSkill(
                to: routine,
                name: skill.name,
                difficulty: skill.difficulty,
                sectionName: selectedSection,
                sectionNumber: sectionOrder,
                isSequence: true,
                sequenceSkills: sequenceSkills,
                categoryName: categoryName
            )
        } else {
            createdSkill = skillService.addSkill(
                to: routine,
                name: skill.name,
                difficulty: skill.difficulty,
                sectionName: selectedSection,
                sectionNumber: sectionOrder,
                categoryName: categoryName
            )
        }
        
        // Store the created skill and show stunt group assignment
        if let skill = createdSkill {
            self.createdSkill = skill
            showingStuntGroupAssignment = true
        }
    }
    
    private func assignSkillToAthlete() {
        guard let skill = selectedSkill,
              !selectedSection.isEmpty else { return }
        
        // Find the routine
        guard let team = athlete.team,
              let routine = team.routine else { return }
        
        // Get the next section order for the selected section
        let skillService = SkillManagementService(context: viewContext)
        let sectionOrder = skillService.getNextSectionOrder(for: routine)
        let categoryName = selectedCategory?.value(forKey: "name") as? String
        
        if skill.isSequence, let sequenceSkills = skill.sequenceSkills {
            _ = skillService.addSkill(
                to: routine,
                name: skill.name,
                difficulty: skill.difficulty,
                sectionName: selectedSection,
                sectionNumber: sectionOrder,
                isSequence: true,
                sequenceSkills: sequenceSkills,
                categoryName: categoryName
            )
        } else {
            _ = skillService.addSkill(
                to: routine,
                name: skill.name,
                difficulty: skill.difficulty,
                sectionName: selectedSection,
                sectionNumber: sectionOrder,
                categoryName: categoryName
            )
        }
        
        // Assign the athlete to the skill
        Task {
            await assignAthleteToSkill(skillName: skill.name, sectionName: selectedSection)
        }
        
        dismiss()
    }
    
    private func assignAthleteToSkill(skillName: String, sectionName: String) async {
        // Find the skill that was just created
        let request: NSFetchRequest<Skill> = NSFetchRequest(entityName: "Skill")
        request.predicate = NSPredicate(format: "name == %@ AND sectionName == %@", skillName, sectionName)
        
        do {
            let skills = try viewContext.fetch(request)
            if let skill = skills.first {
                // Use the async assignment method
                appState.skillViewModel.assignAthlete(athlete, to: skill, context: viewContext)
                
                // Notify that athlete data changed
                NotificationCenter.default.post(name: .athleteDataChanged, object: nil)
            }
        } catch {
            print("Error assigning athlete to skill: \(error)")
        }
    }
}

// MARK: - Preview

#Preview {
    let context = PersistenceController.preview.container.viewContext
    let athlete = Athlete(context: context)
    athlete.id = UUID()
    athlete.name = "John Doe"

    return NavigationStack {
        AthleteSkillSelectionView(athlete: athlete)
            .environment(\.managedObjectContext, context)
            .environmentObject(AppStateManager.shared)
            .environmentObject(AthleteViewModel())
    }
}
