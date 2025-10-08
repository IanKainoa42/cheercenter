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
    
    private func loadCategories() {
        availableCategories = CategoryService.shared.getAllCategories()
        if selectedCategory == nil {
            selectedCategory = getDefaultCategory(for: sectionName)
        }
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

    private var selectedOfficialSkills: [OfficialSkill] {
        let keys = selectedSkillKeys
        return allSkills
            .filter { keys.contains(Self.skillKey(for: $0)) }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    var body: some View {
        NavigationView { mainContent() }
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
        VStack(spacing: 16) {
            Text("Add Official Skills")
                .font(.title3)
                .fontWeight(.semibold)

            Text("Level \(teamLevel) Skills")
                .font(.callout)
                .foregroundColor(.secondary)

            Picker("Category", selection: $selectedCategory) {
                Text("All Categories").tag(nil as NSManagedObject?)
                ForEach(availableCategories, id: \.objectID) { category in
                    Text(category.value(forKey: "name") as? String ?? "Unknown")
                        .tag(category as NSManagedObject?)
                }
            }
            .pickerStyle(MenuPickerStyle())

            HStack {
                Image(systemName: "magnifyingglass").foregroundColor(.secondary)
                TextField("Search skills...", text: $searchText)
                    .textInputAutocapitalization(.words)
                    .autocorrectionDisabled()
                    .onTapGestureWithHaptic(.light) {
                        // Search bar tapped - haptic feedback provided
                    }
            }
            .padding()
            #if os(iOS)
            .background(Color(UIColor.systemGray6))
            #else
            .background(Color.gray.opacity(0.12))
            #endif
            .cornerRadius(10)
        }
        .padding()
        #if os(iOS)
        .background(Color(UIColor.systemBackground))
        #endif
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
                        SelectableSkillRow(
                            skill: skill,
                            isSelected: selectedSkillKeys.contains(Self.skillKey(for: skill)),
                            onToggle: { toggleSelection(for: skill) }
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
                .background(Color(.systemBackground))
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
            Button("Cancel", action: { dismiss() })
        }
        
        ToolbarItem(placement: .navigationBarTrailing) {
            HStack(spacing: 12) {
                if !selectedOfficialSkills.isEmpty {
                    Button("Clear All", action: { 
                        selectedSkillKeys.removeAll()
                    })
                    .foregroundColor(.red)
                    .font(.caption)
                }
                
                Button("Add Skills (\(selectedOfficialSkills.count))", action: { 
                    showingSaveConfirmation = true
                })
                    .disabled(selectedOfficialSkills.isEmpty)
                    .foregroundColor(selectedOfficialSkills.isEmpty ? .gray : .blue)
                    .fontWeight(selectedOfficialSkills.isEmpty ? .regular : .semibold)
                
                Button("Force Exit") {
                    dismiss()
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
        let categoryName = selectedCategory?.value(forKey: "name") as? String
        
        for skill in selectedOfficialSkills {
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
        OfficialSkillsData.shared.getSkillsForLevel(teamLevel) { skills in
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
        }
    }

    private func difficultyColor(for skill: OfficialSkill) -> Color {
        switch skill.difficulty {
        case "Level Appropriate":
            return .green
        case "Advanced Level Appropriate":
            return .orange
        case "Elite Level Appropriate":
            return .red
        default:
            return .gray
        }
    }

    private static func getDefaultCategory(for sectionName: String) -> String {
        let lowered = sectionName.lowercased()
        if lowered.contains("running tumbling") {
            return "Running Tumbling"
        } else if lowered.contains("standing tumbling") {
            return "Standing Tumbling"
        } else if lowered.contains("stunt") {
            return "Stunts - Combination/Other"
        } else if lowered.contains("toss") {
            return "Tosses"
        } else {
            return "All"
        }
    }

    private static func skillKey(for skill: OfficialSkill) -> String {
        "\(skill.name)|\(skill.difficulty)|\(skill.category)"
    }
}

private struct SelectableSkillRow: View {
    let skill: OfficialSkill
    let isSelected: Bool
    let onToggle: () -> Void

    var body: some View {
        Button(action: onToggle) {
            HStack(alignment: .top, spacing: 12) {
                // Selection indicator
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .foregroundColor(isSelected ? .blue : .gray)
                    .imageScale(.large)
                    .frame(width: 24, height: 24)
                
                VStack(alignment: .leading, spacing: 6) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(skill.name)
                            .font(.headline)
                            .foregroundColor(isSelected ? .blue : .primary)
                        
                        Spacer()
                        
                        Text(skill.difficulty)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(difficultyColor)
                            .foregroundColor(.white)
                            .cornerRadius(8)
                    }

                    if skill.isSequence, let sequenceSkills = skill.sequenceSkills {
                        Text("Sequence: \(sequenceSkills)")
                            .font(.caption)
                            .foregroundColor(.orange)
                            .italic()
                    }

                    Text(skill.category)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
            }
            .padding(.vertical, 8)
            .padding(.horizontal, 12)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(isSelected ? Color.blue.opacity(0.1) : Color.clear)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(isSelected ? Color.blue : Color.gray.opacity(0.3), lineWidth: isSelected ? 2 : 1)
                    )
            )
        }
        .buttonStyle(PlainButtonStyle())
    }

    private var difficultyColor: Color {
        switch skill.difficulty {
        case "Level Appropriate":
            return .green
        case "Advanced Level Appropriate":
            return .orange
        case "Elite Level Appropriate":
            return .red
        default:
            return .gray
        }
    }
}
