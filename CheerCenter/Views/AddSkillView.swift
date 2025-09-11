import SwiftUI
import CoreData
#if canImport(UIKit)
import UIKit
#endif
// Import debugLog function
import Foundation


struct AddSkillView: View {
    let section: Section
    @EnvironmentObject var skillViewModel: SkillViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var selectedCategory: String
    @State private var searchText = ""
    @State private var selectedSkill: OfficialSkill?
    @State private var isShowingConfirmation = false
    @State private var allSkills: [OfficialSkill] = []
    @State private var isLoadingSkills = true
    @State private var isScoringOverlayVisible = false

    init(section: Section) {
        self.section = section
        self._selectedCategory = State(initialValue: Self.getDefaultCategory(for: section))
    }
    
    private static func getDefaultCategory(for section: Section) -> String {
        guard let sectionName = section.name?.lowercased() else { return "All" }
        
        if sectionName.contains("running tumbling") {
            return "Running Tumbling"
        } else if sectionName.contains("standing tumbling") {
            return "Standing Tumbling"
        } else if sectionName.contains("stunt") {
            return "Stunts - Combination/Other"
        } else if sectionName.contains("toss") {
            return "Tosses"
        } else {
            return "All"
        }
    }
    
    private var teamLevel: Int {
        Int(section.routine?.team?.level ?? 1)
    }
    
    private let categories = ["All", "Stunts - Release Style", "Stunts - Inversion Style", "Stunts - Twisting", "Stunts - Combination/Other", "Stunts - Dismount", "Standing Tumbling", "Running Tumbling", "Tosses"]
    
    private var filteredSkills: [OfficialSkill] {
        var filtered = allSkills

        if selectedCategory != "All" {
            filtered = filtered.filter { $0.category == selectedCategory }
        }

        if !searchText.isEmpty {
            filtered = filtered.filter { $0.name.localizedCaseInsensitiveContains(searchText) }
        }

        return filtered
    }

    private func loadSkills() {
        OfficialSkillsData.shared.getSkillsForLevel(teamLevel) { skills in
            DispatchQueue.main.async {
                self.allSkills = skills
                self.isLoadingSkills = false
                debugLog("Loaded \(skills.count) skills for level \(teamLevel)")
            }
        }
    }
    
    var body: some View {
        NavigationView {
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
                    
                    // Category Picker
                    Picker("Category", selection: $selectedCategory) {
                        ForEach(categories, id: \.self) { category in
                            Text(category)
                                .tag(category)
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
                    .background(Color(UIColor.systemGray6))
                    .cornerRadius(10)
                    .padding(.horizontal)
                }
                .padding()
                .background(Color(UIColor.systemBackground))
                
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
                        SkillRowView(skill: skill) {
                            selectedSkill = skill
                        }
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
                ToolbarItem(placement: .bottomBar) {
                    Button("Review Selection") {
                        isShowingConfirmation = true
                    }
                    .disabled(selectedSkill == nil)
                }
            })
        }
        .onAppear {
            isScoringOverlayVisible = false
            loadSkills()
        }
        .sheet(isPresented: $isShowingConfirmation) {
            if let skill = selectedSkill {
                SkillConfirmationView(skill: skill, section: section, onSkillAdded: {
                    // Close confirmation and the AddSkillView after saving
                    isShowingConfirmation = false
                    dismiss()
                })
                .environmentObject(skillViewModel)
            }
        }
        // Prevent accidental or programmatic swipe-to-dismiss while working in this sheet
        .interactiveDismissDisabled(true)
        .onDisappear { debugLog("AddSkillView dismissed") }
    }
}

struct SkillConfirmationView: View {
    let skill: OfficialSkill
    let section: Section
    let onSkillAdded: () -> Void

    @EnvironmentObject var skillViewModel: SkillViewModel
    @Environment(\.dismiss) private var dismiss

    init(skill: OfficialSkill, section: Section, onSkillAdded: @escaping () -> Void) {
        self.skill = skill
        self.section = section
        self.onSkillAdded = onSkillAdded
    }

    var body: some View {
        NavigationView {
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

                Button("Add to Section") {
                    if skill.isSequence, let sequenceSkills = skill.sequenceSkills {
                        skillViewModel.addSkillSequence(to: section, name: skill.name, difficulty: skill.difficulty, sequenceSkills: sequenceSkills)
                    } else {
                        skillViewModel.addSkill(to: section, name: skill.name, difficulty: skill.difficulty)
                    }
                    // Notify parent that skill was added
                    onSkillAdded()
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.blue)
                .foregroundColor(.white)
                .cornerRadius(12)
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
}

#Preview {
    let section = createPreviewSection()
    NavigationView {
        AddSkillView(section: section)
            .environmentObject(SkillViewModel())
    }
}

private func createPreviewSection() -> Section {
    let context = PersistenceController.shared.container.viewContext
    let section = Section(context: context)
    section.id = UUID()
    section.name = "Opening"
    section.order = 0
    return section
}
