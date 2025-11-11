import CoreData
import SwiftUI

struct AddSkillView: View {
    let routine: Routine
    let sectionName: String
    let sectionNumber: Int16
    let filterToStuntSkillsOnly: Bool
    @EnvironmentObject var skillViewModel: SkillViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    @State private var selectedCategory: NSManagedObject?
    @State private var searchText = ""
    @State private var selectedSkill: OfficialSkill?
    @State private var isShowingConfirmation = false
    @State private var allSkills: [OfficialSkill] = []
    @State private var isLoadingSkills = true
    @State private var availableCategories: [NSManagedObject] = []
    @State private var selectedTab: Int = 0
    
    // Computed property to ensure button state is always current
    private var isButtonEnabled: Bool {
        selectedSkill != nil
    }
    
    private var buttonBackgroundColor: Color {
        selectedSkill == nil ? Color.gray.opacity(0.6) : Color.blue
    }

    init(routine: Routine, sectionName: String, sectionNumber: Int16, filterToStuntSkillsOnly: Bool = false) {
        self.routine = routine
        self.sectionName = sectionName
        self.sectionNumber = sectionNumber
        self.filterToStuntSkillsOnly = filterToStuntSkillsOnly
        self._selectedCategory = State(initialValue: nil)
    }
    
    private var teamLevel: Int {
        Int(routine.team?.level ?? 1)
    }
    
    private var skillsForSelectedTab: [OfficialSkill] {
        let categoryName = SkillCategoryConstants.mainCategories[selectedTab]
        return SkillFilteringHelpers.filterSkillsForTab(filteredSkills, categoryName: categoryName)
    }
    
    private var filteredSkills: [OfficialSkill] {
        SkillFilteringHelpers.filterSkills(
            allSkills,
            category: selectedCategory,
            searchText: searchText,
            filterToStuntSkillsOnly: filterToStuntSkillsOnly
        )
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
            selectedCategory = SkillFilteringHelpers.getDefaultCategoryObject(
                for: sectionName,
                from: availableCategories
            )
        }
    }
    
    var body: some View {
        VStack(spacing: 0) {
                // Header
                VStack(spacing: 16) {
                    Text("Add Official Skill")
                        .font(.title2)
                        .fontWeight(.semibold)
                    
                    Text("Level \(teamLevel) Skills")
                        .font(.headline)
                        .foregroundColor(.secondary)
                        .padding(.horizontal)
                    
                    // Selection status
                    if let selectedSkill = selectedSkill {
                        HStack {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(.green)
                            Text("Selected: \(selectedSkill.name)")
                                .font(.subheadline)
                                .fontWeight(.medium)
                            Spacer()
                            Text("Tap 'Confirm Selection' below")
                                .font(.caption)
                                .foregroundColor(.blue)
                        }
                        .padding(.horizontal)
                        .padding(.vertical, 8)
                        .background(Color.green.opacity(0.1))
                        .cornerRadius(8)
                        .padding(.horizontal)
                    } else {
                        HStack {
                            Image(systemName: "exclamationmark.circle")
                                .foregroundColor(.orange)
                            Text("Select a skill from the list below")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }
                        .padding(.horizontal)
                        .padding(.vertical, 8)
                        .background(Color.orange.opacity(0.1))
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
                                ForEach(Array(SkillCategoryConstants.mainCategories.enumerated()), id: \.offset) { index, category in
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
                ActionButtonView(
                    title: "Confirm Selection",
                    action: {
                        isShowingConfirmation = true
                    },
                    style: .primary,
                    isLoading: false,
                    isDisabled: !isButtonEnabled,
                    iconName: "checkmark.circle.fill"
                )
                .padding(.horizontal)
                .padding(.bottom, 8)
            }
            .onAppear {
                loadCategories()
                loadSkills()
            }
            .sheet(isPresented: $isShowingConfirmation) {
                if let skill = selectedSkill {
                    SkillConfirmationView(skill: skill, routine: routine, sectionName: sectionName, sectionNumber: sectionNumber, selectedCategory: selectedCategory) {
                        // Close confirmation and the AddSkillView after saving
                        isShowingConfirmation = false
                        dismiss()
                    }
                    .environmentObject(skillViewModel)
                }
            }
            // Prevent accidental or programmatic swipe-to-dismiss while working in this sheet
            .interactiveDismissDisabled(selectedSkill != nil)
            .onDisappear { }
        }
    }

struct SkillConfirmationView: View {
    let skill: OfficialSkill
    let routine: Routine
    let sectionName: String
    let sectionNumber: Int16
    let selectedCategory: NSManagedObject?
    let onSkillAdded: () -> Void
    
    @EnvironmentObject var skillViewModel: SkillViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    
    init(skill: OfficialSkill, routine: Routine, sectionName: String, sectionNumber: Int16, selectedCategory: NSManagedObject?, onSkillAdded: @escaping () -> Void) {
        self.skill = skill
        self.routine = routine
        self.sectionName = sectionName
        self.sectionNumber = sectionNumber
        self.selectedCategory = selectedCategory
        self.onSkillAdded = onSkillAdded
    }

    var body: some View {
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

                    if skill.isSequence, let sequenceSkills = skill.sequenceSkills {
                        Text("Sequence: \(sequenceSkills)")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                }
                .padding()
                .background(Color.gray.opacity(0.1))
                .cornerRadius(12)
                
                // Note about automatic quantity calculation
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Image(systemName: "info.circle")
                            .foregroundColor(.blue)
                        Text("Quantity will be determined by athlete/stunt group assignments")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.blue.opacity(0.1))
                    .cornerRadius(6)
                }
                .padding(.horizontal)

                ActionButtonView(
                    title: "Add Skill to Section",
                    action: {
                        let skillService = SkillManagementService(context: viewContext)
                        let categoryName = selectedCategory?.value(forKey: "name") as? String ?? skill.category
                        if skill.isSequence, let sequenceSkills = skill.sequenceSkills {
                            _ = skillService.addSkill(to: routine, name: skill.name, difficulty: skill.difficulty, sectionName: sectionName, sectionNumber: sectionNumber, isSequence: true, sequenceSkills: sequenceSkills, categoryName: categoryName)
                        } else {
                            _ = skillService.addSkill(to: routine, name: skill.name, difficulty: skill.difficulty, sectionName: sectionName, sectionNumber: sectionNumber, categoryName: categoryName)
                        }
                        // Notify parent that skill was added
                        onSkillAdded()
                    },
                    style: .primary,
                    isLoading: false,
                    isDisabled: false,
                    iconName: "plus.circle.fill"
                )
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

#Preview {
    let context = PersistenceController.shared.container.viewContext
    let routine = Routine(context: context)
    routine.id = UUID()
    routine.createdDate = Date()

    return AddSkillView(routine: routine, sectionName: "Opening", sectionNumber: 1, filterToStuntSkillsOnly: false)
        .environment(\.managedObjectContext, context)
        .environmentObject(SkillViewModel())
}
