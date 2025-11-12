//
//  BulkAddSkillsView.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import CoreData
import SwiftUI

struct BulkAddSkillsView: View {
    let routine: Routine
    let sectionName: String
    let sectionNumber: Int16
    @EnvironmentObject var skillViewModel: SkillViewModel
    @Environment(\.dismiss)
    private var dismiss
    @Environment(\.managedObjectContext)
    private var viewContext
    @State private var selectedSkillKeys: Set<String> = []
    @State private var selectedCategory: NSManagedObject?
    @State private var searchText = ""
    @State private var allSkills: [OfficialSkill] = []
    @State private var isLoadingSkills = true
    @State private var availableCategories: [NSManagedObject] = []
    @State private var selectedTab: Int = 0
    @State private var showingSaveConfirmation = false

    init(routine: Routine, sectionName: String, sectionNumber: Int16) {
        self.routine = routine
        self.sectionName = sectionName
        self.sectionNumber = sectionNumber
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
            filterToStuntSkillsOnly: false
        )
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

    private var selectedOfficialSkills: [OfficialSkill] {
        let keys = selectedSkillKeys
        return allSkills
            .filter { keys.contains(Self.skillKey(for: $0)) }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    var body: some View {
        NavigationStack { mainContent() }
            .navigationTitle("Bulk Add Skills")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { bulkToolbar() }
        .onAppear {
            loadCategories()
            loadSkills()
        }
        .alert("Confirm Skill Addition", isPresented: $showingSaveConfirmation) {
            Button("Cancel", role: .cancel) { }
            Button("Add \(selectedOfficialSkills.count) Skills", role: .destructive) {
                addSelectedSkills()
            }
        } message: {
            Text("Are you sure you want to add \(selectedOfficialSkills.count) skills to \(sectionName)?")
        }
    }

    @ViewBuilder
    private func mainContent() -> some View {
        VStack(spacing: 0) {
            headerFiltersView
            Divider()
            skillsContentView()
            selectedChipsView()
        }
    }

    private var headerFiltersView: some View {
        BulkAddSkillsHeaderView(
            selectedCategory: $selectedCategory,
            availableCategories: availableCategories,
            searchText: $searchText,
            teamLevel: teamLevel,
            onSearchTap: nil
        )
    }

    @ViewBuilder
    private func skillsContentView() -> some View {
        if isLoadingSkills {
            VStack(spacing: 12) {
                ProgressView().scaleEffect(1.2)
                Text("Loading official skills...")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if filteredSkills.isEmpty {
            VStack(spacing: 12) {
                Image(systemName: "list.bullet")
                    .font(.system(size: 28))
                    .foregroundColor(.secondary)
                Text("No skills match your filters")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding()
        } else {
            VStack(spacing: 0) {
                // Select All / Clear All buttons
                HStack {
                    Button("Select All") {
                        let allKeys = Set(filteredSkills.map { Self.skillKey(for: $0) })
                        selectedSkillKeys.formUnion(allKeys)
                    }
                    .foregroundColor(.blue)
                    .font(.caption)
                    
                    Spacer()
                    
                    if !selectedSkillKeys.isEmpty {
                        Button("Clear All") {
                            selectedSkillKeys.removeAll()
                        }
                        .foregroundColor(.red)
                        .font(.caption)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(Color.gray.opacity(0.1))
                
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
                    List(skillsForSelectedTab, id: \.id) { skill in
                        SkillRowView(
                            skill: skill,
                            onTap: { toggleSelection(for: skill) },
                            isSelected: selectedSkillKeys.contains(Self.skillKey(for: skill)),
                            isSelectable: true
                        )
                        .listRowBackground(
                            selectedSkillKeys.contains(Self.skillKey(for: skill))
                            ? Color.blue.opacity(0.08)
                            : Color.clear
                        )
                    }
                    .listStyle(PlainListStyle())
                }
            }
            .safeAreaInset(edge: .bottom) {
                // Prominent save button at bottom
                Button(action: {
                    showingSaveConfirmation = true
                }) {
                    HStack {
                        Image(systemName: "plus.circle.fill")
                        Text("Add \(selectedOfficialSkills.count) Skills to Section")
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(selectedOfficialSkills.isEmpty ? Color.gray : Color.green)
                    .foregroundColor(.white)
                    .cornerRadius(12)
                    .font(.headline)
                    .fontWeight(.semibold)
                }
                .disabled(selectedOfficialSkills.isEmpty)
                .padding(.horizontal)
                .padding(.bottom, 8)
                .background(Color.white)
            }
        }
    }

    @ViewBuilder
    private func selectedChipsView() -> some View {
        if !selectedOfficialSkills.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text("Selected Skills (\(selectedOfficialSkills.count))")
                    .font(.headline)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(selectedOfficialSkills, id: \.id) { skill in
                            HStack(spacing: 6) {
                                Text(skill.name)
                                    .font(.caption)
                                    .fontWeight(.medium)
                                Text(skill.difficulty)
                                    .font(.caption2)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(difficultyColor(for: skill))
                                    .foregroundColor(.white)
                                    .cornerRadius(6)
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Color.blue.opacity(0.15))
                            .cornerRadius(10)
                        }
                    }
                    .padding(.horizontal)
                }
            }
            .padding()
        }
    }

    @ToolbarContentBuilder
    private func bulkToolbar() -> some ToolbarContent {
        ToolbarItem(placement: .navigationBarLeading) {
            Button("Cancel") { dismiss() }
        }
        
        ToolbarItem(placement: .navigationBarTrailing) {
            if !selectedOfficialSkills.isEmpty {
                Button("Clear All") {
                    selectedSkillKeys.removeAll()
                }
                .foregroundColor(.red)
                .font(.caption)
            }
        }
    }

    private func toggleSelection(for skill: OfficialSkill) {
        let key = Self.skillKey(for: skill)
        if selectedSkillKeys.contains(key) {
            selectedSkillKeys.remove(key)
        } else {
            selectedSkillKeys.insert(key)
        }
    }

    private func addSelectedSkills() {
        guard !selectedOfficialSkills.isEmpty else { return }

        let skillService = SkillManagementService(context: viewContext)
        let explicitCategory = selectedCategory?.value(forKey: "name") as? String
        
        for skill in selectedOfficialSkills {
            let categoryName = explicitCategory ?? skill.category
            if skill.isSequence, let sequenceSkills = skill.sequenceSkills {
                _ = skillService.addSkill(
                    to: routine,
                    name: skill.name,
                    difficulty: skill.difficulty,
                    sectionName: sectionName,
                    sectionNumber: sectionNumber,
                    isSequence: true,
                    sequenceSkills: sequenceSkills,
                    categoryName: categoryName
                )
            } else {
                _ = skillService.addSkill(
                    to: routine,
                    name: skill.name,
                    difficulty: skill.difficulty,
                    sectionName: sectionName,
                    sectionNumber: sectionNumber,
                    categoryName: categoryName
                )
            }
        }

        dismiss()
    }

    private func loadSkills() {
        isLoadingSkills = true
        OfficialSkillsData.shared.getSkillsForLevel(teamLevel) { result in
            switch result {
            case .success(let skills):
                let sorted = skills.sorted { lhs, rhs in
                    if lhs.category != rhs.category {
                        return lhs.category < rhs.category
                    }
                    if lhs.difficulty != rhs.difficulty {
                        return lhs.difficulty < rhs.difficulty
                    }
                    return lhs.name < rhs.name
                }
                allSkills = sorted
                let availableKeys = Set(sorted.map { Self.skillKey(for: $0) })
                selectedSkillKeys = selectedSkillKeys.intersection(availableKeys)
                isLoadingSkills = false
            case .failure(let error):
                print("Error loading skills: \(error)")
                allSkills = []
                isLoadingSkills = false
            }
        }
    }

    private func difficultyColor(for skill: OfficialSkill) -> Color {
        DifficultyColorHelper.color(for: skill)
    }

    private static func skillKey(for skill: OfficialSkill) -> String {
        "\(skill.name)|\(skill.difficulty)|\(skill.category)"
    }
}
