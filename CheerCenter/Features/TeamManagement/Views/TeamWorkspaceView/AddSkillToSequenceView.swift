import CoreData
import Foundation
import SwiftUI

/// View for adding a skill to a sequence (as a child of the sequence)
struct AddSkillToSequenceView: View {
    let routine: Routine
    let sequence: Skill // The parent sequence
    let sectionName: String
    @ObservedObject var skillViewModel: SkillViewModel
    
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    @State private var selectedCategory: NSManagedObject?
    @State private var searchText = ""
    @State private var selectedSkill: OfficialSkill?
    @State private var isShowingConfirmation = false
    @State private var allSkills: [OfficialSkill] = []
    @State private var isLoadingSkills = true
    @State private var availableCategories: [NSManagedObject] = []
    @State private var buttonRefreshID = UUID()
    @State private var selectedTab: Int = 0
    
    private var isButtonEnabled: Bool {
        selectedSkill != nil
    }
    
    private var buttonBackgroundColor: Color {
        selectedSkill == nil ? Color.gray.opacity(0.6) : Color.blue
    }
    
    private var teamLevel: Int {
        Int(routine.team?.level ?? 1)
    }
    
    private var mainCategories: [String] {
        SkillCategoryConstants.mainCategories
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
    
    private var filteredSkills: [OfficialSkill] {
        var filtered = allSkills
        
        // Filter to stunt/toss skills only
        filtered = filtered.filter { skill in
            skill.category.hasPrefix("Stunts") || skill.category == "Tosses"
        }
        
        if let selectedCategory = selectedCategory,
           let categoryName = selectedCategory.value(forKey: "name") as? String {
            filtered = filtered.filter { skill in
                switch categoryName {
                case "Stunt":
                    return skill.category.hasPrefix("Stunts")
                case "Toss":
                    return skill.category == "Tosses"
                default:
                    return true
                }
            }
        }
        
        if !searchText.isEmpty {
            filtered = filtered.filter { $0.name.localizedCaseInsensitiveContains(searchText) }
        }
        
        return filtered
    }
    
    private func loadSkills() {
        let level = Int(routine.team?.level ?? 1)
        Task {
            let skills = OfficialSkillsData.shared.getSkillsForLevel(level)
            await MainActor.run {
                self.allSkills = skills
                self.isLoadingSkills = false
            }
        }
    }
    
    private func loadCategories() {
        availableCategories = CategoryService.shared.getAllCategories()
        if selectedCategory == nil {
            selectedCategory = availableCategories.first { ($0.value(forKey: "name") as? String) == "Stunt" }
        }
    }
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Header
                VStack(spacing: 16) {
                    Text("Add Skill to Sequence")
                        .font(.title2)
                        .fontWeight(.semibold)
                    
                    Text("Sequence: \(sequence.name ?? "Unknown")")
                        .font(.headline)
                        .foregroundColor(.secondary)
                        .padding(.horizontal)
                    
                    if let selectedSkill = selectedSkill {
                        HStack {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(.green)
                            Text("Selected: \(selectedSkill.name)")
                                .font(.subheadline)
                                .fontWeight(.medium)
                        }
                        .padding(.horizontal)
                        .padding(.vertical, 8)
                        .background(Color.green.opacity(0.1))
                        .cornerRadius(8)
                        .padding(.horizontal)
                    }
                    
                    // Category Picker
                    Picker("Category", selection: $selectedCategory) {
                        Text("All Categories")
                            .tag(nil as NSManagedObject?)
                        ForEach(availableCategories, id: \.objectID) { category in
                            Text(category.value(forKey: "name") as? String ?? "Unknown")
                                .tag(category as NSManagedObject?)
                        }
                    }
                    .pickerStyle(MenuPickerStyle())
                    .padding(.horizontal)
                    
                    // Search Bar
                    HStack {
                        Image(systemName: "magnifyingglass")
                            .foregroundColor(.secondary)
                        TextField("Search skills...", text: $searchText)
                            .textInputAutocapitalization(.words)
                            .autocorrectionDisabled()
                    }
                    .padding()
                    #if os(iOS)
                    .background(Color(UIColor.systemGray6))
                    #else
                    .background(Color.gray.opacity(0.12))
                    #endif
                    .cornerRadius(10)
                    .padding(.horizontal)
                }
                .padding()
                #if os(iOS)
                .background(Color(UIColor.systemBackground))
                #else
                .background(Color.clear)
                #endif
                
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
                        .background(Color.gray.opacity(0.1))
                        
                        // Skills List for Selected Tab
                        List(skillsForSelectedTab, id: \.name) { skill in
                            SkillRowView(
                                skill: skill,
                                onTap: {
                                    selectedSkill = skill
                                    buttonRefreshID = UUID()
                                },
                                isSelected: selectedSkill?.name == skill.name && selectedSkill?.difficulty == skill.difficulty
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
                    isShowingConfirmation = true
                }) {
                    HStack {
                        Image(systemName: "checkmark.circle.fill")
                        Text("Confirm Selection")
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(buttonBackgroundColor)
                    .foregroundColor(.white)
                    .cornerRadius(12)
                }
                .disabled(!isButtonEnabled)
                .id(buttonRefreshID)
                .padding(.horizontal)
                .padding(.bottom, 8)
                .background(Color.white)
            }
            .onAppear {
                loadCategories()
                loadSkills()
            }
            .sheet(isPresented: $isShowingConfirmation) {
                if let skill = selectedSkill {
                    SkillConfirmationForSequenceView(
                        skill: skill,
                        routine: routine,
                        sequence: sequence,
                        sectionName: sectionName,
                        selectedCategory: selectedCategory
                    ) {
                        isShowingConfirmation = false
                        dismiss()
                    }
                    .environmentObject(skillViewModel)
                }
            }
            .interactiveDismissDisabled(selectedSkill != nil)
        }
    }
}

/// Confirmation view specifically for adding skills to sequences
struct SkillConfirmationForSequenceView: View {
    let skill: OfficialSkill
    let routine: Routine
    let sequence: Skill
    let sectionName: String
    let selectedCategory: NSManagedObject?
    let onSkillAdded: () -> Void
    
    @EnvironmentObject var skillViewModel: SkillViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Text("Confirm Skill Addition")
                    .font(.title2)
                    .fontWeight(.semibold)
                
                VStack(alignment: .leading, spacing: 12) {
                    Text("Skill: \(skill.name)")
                        .font(.headline)
                    
                    Text("Difficulty: \(skill.difficulty)")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    
                    Text("Category: \(skill.category)")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    
                    Text("Will be added to sequence: \(sequence.name ?? "Unknown")")
                        .font(.subheadline)
                        .foregroundColor(.blue)
                        .fontWeight(.medium)
                }
                .padding()
                .background(Color.gray.opacity(0.1))
                .cornerRadius(12)
                
                Button(action: {
                    // Create skill and link it to the sequence as a child
                    let skillService = SkillManagementService(context: viewContext)
                    let categoryName = selectedCategory?.value(forKey: "name") as? String ?? skill.category
                    
                    // Get the next order for skills in this sequence
                    let existingChildSkills = (sequence.childSkills as? Set<Skill> ?? [])
                    let nextOrder = Int16(existingChildSkills.count + 1)
                    
                    // Create the skill
                    if skill.isSequence, let sequenceSkills = skill.sequenceSkills {
                        // If it's a sequence skill, still create it as a regular skill within the parent sequence
                        let newSkill = skillService.addSkill(
                            to: routine,
                            name: skill.name,
                            difficulty: skill.difficulty,
                            sectionName: sectionName,
                            sectionNumber: nextOrder,
                            isSequence: false, // Child skills are not sequences
                            sequenceSkills: sequenceSkills,
                            categoryName: categoryName
                        )
                        // Link to parent sequence
                        newSkill?.parentSequence = sequence
                    } else {
                        let newSkill = skillService.addSkill(
                            to: routine,
                            name: skill.name,
                            difficulty: skill.difficulty,
                            sectionName: sectionName,
                            sectionNumber: nextOrder,
                            categoryName: categoryName
                        )
                        // Link to parent sequence
                        newSkill?.parentSequence = sequence
                        newSkill?.isSequence = false // Ensure it's not a sequence itself
                    }
                    
                    // Link to section if it exists
                    // The skill service should handle this, but ensure it's set
                    if let sections = routine.sections?.allObjects as? [Section],
                       let _ = sections.first(where: { $0.name == sectionName }) {
                        // Section exists and will be linked by the skill service
                    }
                    
                    try? viewContext.save()
                    onSkillAdded()
                }) {
                    HStack {
                        Image(systemName: "plus.circle.fill")
                        Text("Add Skill to Sequence")
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.green)
                    .foregroundColor(.white)
                    .cornerRadius(12)
                    .font(.headline)
                    .fontWeight(.semibold)
                }
                .padding(.horizontal)
                
                Spacer()
            }
            .padding()
            .navigationTitle("Confirm")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
        }
    }
}

// MARK: - Preview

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
        
        let sequence = Skill(context: context)
        sequence.id = UUID()
        sequence.name = "Elite Sequence"
        sequence.isSequence = true
        sequence.sectionName = "Stunts"
        sequence.sectionOrder = 1
        sequence.routine = routine
        
        _ = try? context.save()
        
        let skillViewModel = SkillViewModel(coreDataService: BaseCoreDataService(context: context))
        
        return AddSkillToSequenceView(
            routine: routine,
            sequence: sequence,
            sectionName: "Stunts",
            skillViewModel: skillViewModel
        )
        .environment(\.managedObjectContext, context)
    }
    return makePreview()
}
#endif