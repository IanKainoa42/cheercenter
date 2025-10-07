import SwiftUI
import CoreData
import Foundation


struct AddSkillView: View {
    let routine: Routine
    let sectionName: String
    let sectionNumber: Int16
    @EnvironmentObject var skillViewModel: SkillViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    @State private var selectedCategory: NSManagedObject?
    @State private var searchText = ""
    @State private var selectedSkill: OfficialSkill?
    @State private var isShowingConfirmation = false
    @State private var allSkills: [OfficialSkill] = []
    @State private var isLoadingSkills = true
    @State private var isScoringOverlayVisible = false
    @State private var availableCategories: [NSManagedObject] = []
    @State private var buttonRefreshID = UUID()
    
    // Computed property to ensure button state is always current
    private var isButtonEnabled: Bool {
        selectedSkill != nil
    }
    
    private var buttonBackgroundColor: Color {
        selectedSkill == nil ? Color.gray.opacity(0.6) : Color.blue
    }

    init(routine: Routine, sectionName: String, sectionNumber: Int16) {
        self.routine = routine
        self.sectionName = sectionName
        self.sectionNumber = sectionNumber
        self._selectedCategory = State(initialValue: nil)
    }
    
    private func getDefaultCategory(for sectionName: String) -> NSManagedObject? {
        let name = sectionName.lowercased()
        
        if name.contains("running tumbling") {
            return availableCategories.first { ($0.value(forKey: "name") as? String) == "Running Tumbling" }
        } else if name.contains("standing tumbling") {
            return availableCategories.first { ($0.value(forKey: "name") as? String) == "Standing Tumbling" }
        } else if name.contains("stunt") {
            return availableCategories.first { ($0.value(forKey: "name") as? String) == "Stunt" }
        } else if name.contains("toss") {
            return availableCategories.first { ($0.value(forKey: "name") as? String) == "Toss" }
        } else if name.contains("jump") {
            return availableCategories.first { ($0.value(forKey: "name") as? String) == "Jump" }
        } else if name.contains("pyramid") {
            return availableCategories.first { ($0.value(forKey: "name") as? String) == "Pyramid" }
        }
        
        return nil
    }
    
    private var teamLevel: Int {
        Int(routine.team?.level ?? 1)
    }
    
    private var filteredSkills: [OfficialSkill] {
        var filtered = allSkills

        if let selectedCategory = selectedCategory,
           let categoryName = selectedCategory.value(forKey: "name") as? String {
            // Handle category name mapping for filtering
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
                    // Jump skills aren't in official skills data, so return empty
                    return false
                case "Pyramid":
                    // Pyramid skills aren't in official skills data, so return empty
                    return false
                default:
                    return skill.category == categoryName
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
        OfficialSkillsData.shared.getSkillsForLevel(level) { skills in
            DispatchQueue.main.async {
                self.allSkills = skills
                self.isLoadingSkills = false
            }
        }
    }
    
    private func loadCategories() {
        availableCategories = CategoryService.shared.getAllCategories()
        if selectedCategory == nil {
            selectedCategory = getDefaultCategory(for: sectionName)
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
                
                // Skills List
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
                    List(filteredSkills, id: \.name) { skill in
                        SkillRowView(
                            skill: skill,
                            onTap: {
                                print("🔍 Skill tapped: \(skill.name) - \(skill.difficulty)")
                                Task { @MainActor in
                                    selectedSkill = skill
                                    buttonRefreshID = UUID()
                                    print("🔍 selectedSkill set to: \(selectedSkill?.name ?? "nil")")
                                    print("🔍 Button state - isButtonEnabled: \(isButtonEnabled), buttonBackgroundColor: \(buttonBackgroundColor)")
                                }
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
            .navigationTitle("Add Skill")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(content: {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Force Exit") {
                        print("🔍 Force Exit button tapped")
                        dismiss()
                    }
                    .foregroundColor(.red)
                }
            })
            .safeAreaInset(edge: .bottom) {
                // Move the button inside the sheet content as a safe area inset
                Button(action: {
                    print("🔍 Confirm Selection button tapped, selectedSkill: \(selectedSkill?.name ?? "nil")")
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
                .onAppear {
                    print("🔍 Confirm Selection button appeared, selectedSkill: \(selectedSkill?.name ?? "nil"), isButtonEnabled: \(isButtonEnabled)")
                }
                .padding(.horizontal)
                .padding(.bottom, 8)
                .background(Color(.systemBackground))
            }
            .onAppear {
                isScoringOverlayVisible = false
                loadCategories()
                loadSkills()
            }
            .sheet(isPresented: $isShowingConfirmation) {
                if let skill = selectedSkill {
                    SkillConfirmationView(skill: skill, routine: routine, sectionName: sectionName, sectionNumber: sectionNumber, selectedCategory: selectedCategory, onSkillAdded: {
                        // Close confirmation and the AddSkillView after saving
                        isShowingConfirmation = false
                        dismiss()
                    })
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
    
    @State private var attemptCount: Int = 1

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
                .background(Color(.systemGray6))
                .cornerRadius(12)
                
                // Attempt count selector for stunt/toss skills
                if skillViewModel.isStuntSkill(skill.name) || skillViewModel.isTossSkill(skill.name) {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Number of Attempts")
                            .font(.headline)
                        
                        HStack {
                            Text("How many times will this skill be attempted?")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                            Spacer()
                            Stepper(value: $attemptCount, in: 1...10) {
                                Text("\(attemptCount)")
                                    .font(.title2)
                                    .fontWeight(.bold)
                                    .foregroundColor(.blue)
                            }
                        }
                        
                        if attemptCount > 1 {
                            Text("This will create \(attemptCount) attempt containers that you can assign stunt groups to later")
                                .font(.caption)
                                .foregroundColor(.blue)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Color.blue.opacity(0.1))
                                .cornerRadius(6)
                        }
                    }
                    .padding()
                    .background(Color(.systemGray6))
                    .cornerRadius(12)
                }

                Button(action: {
                    let skillService = SkillManagementService(context: viewContext)
                    let categoryName = selectedCategory?.value(forKey: "name") as? String
                    if skill.isSequence, let sequenceSkills = skill.sequenceSkills {
                        _ = skillService.addSkill(to: routine, name: skill.name, difficulty: skill.difficulty, sectionName: sectionName, sectionNumber: sectionNumber, isSequence: true, sequenceSkills: sequenceSkills, attemptCount: attemptCount, categoryName: categoryName)
                    } else {
                        _ = skillService.addSkill(to: routine, name: skill.name, difficulty: skill.difficulty, sectionName: sectionName, sectionNumber: sectionNumber, attemptCount: attemptCount, categoryName: categoryName)
                    }
                    // Notify parent that skill was added
                    onSkillAdded()
                }) {
                    HStack {
                        Image(systemName: "plus.circle.fill")
                        Text("Add Skill to Section")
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
            .toolbar(content: {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            })
    }
}

#Preview {
    let context = PersistenceController.shared.container.viewContext
    let routine = Routine(context: context)
    routine.id = UUID()
    routine.createdDate = Date()

    return AddSkillView(routine: routine, sectionName: "Opening", sectionNumber: 1)
        .environment(\.managedObjectContext, context)
        .environmentObject(SkillViewModel())
}
