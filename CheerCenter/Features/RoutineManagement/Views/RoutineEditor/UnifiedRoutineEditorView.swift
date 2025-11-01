//
//  UnifiedRoutineEditorView.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import CoreData
import Foundation
import SwiftUI
import Combine

/// Unified routine editor that replaces FlexibleRoutineView with a single place to assign, edit, and rearrange skills/sections
/// iPad: 3-column NavigationSplitView (Sections | Skills | Inspector)
/// iPhone: Single-column with sheets/side panels
struct UnifiedRoutineEditorView: View {
    let routine: Routine
    @EnvironmentObject var skillViewModel: SkillViewModel
    @Environment(\.managedObjectContext)
    private var viewContext
    
    // Selection state
    @State private var selectedSection: Int16?
    @State private var selectedSkill: Skill?
    @State private var selectedSkills: Set<NSManagedObjectID> = []
    @State private var isMultiSelectMode = false
    
    // Inspector state
    @State private var inspectorMode: InspectorMode = .none
    @State private var showingInspector = false
    
    // Sheet states
    @State private var showingAddSkill = false
    @State private var showingBulkAdd = false
    @State private var showingRoutineScoring = false
    @State private var showingSectionManagement = false
    
    // Performance optimization
    private let uiDebouncer = Debouncer.shared
    
    @FetchRequest private var skills: FetchedResults<Skill>
    
    // Cached computed properties for better performance
    @State private var groupedSkills: [Int16: [Skill]] = [:]
    @State private var sectionOrder: [Int16] = []
    @State private var selectedSkillsArray: [Skill] = []
    @State private var refreshTrigger = UUID()
    
    init(routine: Routine) {
        self.routine = routine
        self._skills = CoreDataRequestBuilder.createSkillFetchRequestWithCustomSort(for: routine)
    }
    
    // MARK: - Performance Optimized Computed Properties
    
    private func updateCachedProperties() {
        // Filter out child skills (skills that belong to a sequence)
        // These should only appear nested within their parent sequence
        // But DO include sequences themselves - they should appear in sections
        let topLevelSkills = skills.filter { skill in
            skill.parentSequence == nil // Include sequences (they have parentSequence = nil) but exclude their children
        }
        
        let newGroupedSkills = Dictionary(grouping: topLevelSkills) { skill in
            skill.sectionOrder
        }
        
        if groupedSkills != newGroupedSkills {
            groupedSkills = newGroupedSkills
            sectionOrder = newGroupedSkills.keys.sorted()
        }
        
        let newSelectedSkillsArray = selectedSkills.compactMap { objectID in
            viewContext.object(with: objectID) as? Skill
        }
        
        if selectedSkillsArray != newSelectedSkillsArray {
            selectedSkillsArray = newSelectedSkillsArray
        }
    }
    
    var body: some View {
        Group {
            if UIDevice.current.userInterfaceIdiom == .pad { iPadSplitView } else { iPhoneStack }
        }
        .onAppear {
            updateCachedProperties()
        }
        .onChange(of: skills.count) { _ in
            updateCachedProperties()
        }
        .onChange(of: selectedSkills) { _ in
            updateCachedProperties()
        }
        .sheet(isPresented: $showingAddSkill) {
            if let section = selectedSection {
                AddSkillView(routine: routine, sectionName: "Section \(section)", sectionNumber: section)
                    .environmentObject(skillViewModel)
            }
        }
        .sheet(isPresented: $showingBulkAdd) {
            if let section = selectedSection {
                BulkAddSkillsView(routine: routine, sectionName: "Section \(section)", sectionNumber: section)
                    .environmentObject(skillViewModel)
            }
        }
        .sheet(isPresented: $showingRoutineScoring) {
            if let team = routine.team {
                RoutineScoringView(team: team)
                    .environmentObject(skillViewModel)
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .skillAssignmentChanged)) { _ in
            // Force refresh when skill assignments change
            refreshTrigger = UUID()
            updateCachedProperties()
        }
        .onAppear {
            // Select first section by default
            if selectedSection == nil && !sectionOrder.isEmpty {
                selectedSection = sectionOrder.first
            }
        }
    }
}

// MARK: - Toolbar and Layout

private extension UnifiedRoutineEditorView {
    @ToolbarContentBuilder
    func editorToolbar() -> some ToolbarContent {
        // Primary actions - always visible
        ToolbarItem(placement: .navigationBarTrailing) {
            Menu(
                content: {
                    Button("Add Skill") {
                        selectedSection = sectionOrder.first ?? 1
                        showingAddSkill = true
                    }
                    Button("Bulk Add Skills") {
                        selectedSection = sectionOrder.first ?? 1
                        showingBulkAdd = true
                    }
                    Divider()
                    Button("Routine Scoring") {
                        // Navigate to scoring view
                        if routine.team != nil {
                            showingRoutineScoring = true
                        }
                    }
                    Button("Manage Sections") {
                        showingSectionManagement = true
                    }
                    Divider()
                    Button("Assign Stunt Groups") {
                        Task { @MainActor in
                            await skillViewModel.assignStuntGroupsToRoutine(routine)
                        }
                    }
                },
                label: {
                    Image(systemName: "ellipsis.circle")
                        .accessibilityLabel("Routine Actions")
                }
            )
        }

        // Multi-select mode controls
        if isMultiSelectMode {
            ToolbarItem(placement: .navigationBarLeading) {
                Button("Cancel") {
                    isMultiSelectMode = false
                    selectedSkills.removeAll()
                    inspectorMode = .none
                }
                .accessibilityLabel("Exit Multi-Select Mode")
            }
            
            ToolbarItem(placement: .navigationBarTrailing) {
                Button("Select All") {
                    let allSkills = selectedSection.flatMap { groupedSkills[$0] } ?? []
                    selectedSkills = Set(allSkills.map { $0.objectID })
                }
                .accessibilityLabel("Select All Skills")
            }
        }

        // Bulk actions for selected skills
        if !selectedSkills.isEmpty {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button("Actions (\(selectedSkills.count))") {
                    showingInspector = true
                }
                .buttonStyle(.borderedProminent)
                .accessibilityLabel("Bulk Actions for \(selectedSkills.count) Skills")
            }
        }
    }

    var iPadSplitView: some View {
        NavigationSplitView {
            SectionsSidebarView(
                routine: routine,
                sectionOrder: sectionOrder,
                groupedSkills: groupedSkills,
                selectedSection: $selectedSection
            )                { section in
                    selectedSection = section
                    selectedSkill = nil
                    selectedSkills.removeAll()
                    inspectorMode = .none
                }
            .navigationSplitViewColumnWidth(min: 200, ideal: 250, max: 300)
        } content: {
            iPadContentColumn
                .navigationSplitViewColumnWidth(min: 300, ideal: 400, max: 500)
        } detail: {
            if inspectorMode != .none {
                SkillInspectorPanel(
                    mode: inspectorMode,
                    selectedSkill: selectedSkill,
                    selectedSkills: selectedSkillsArray,
                    skillViewModel: skillViewModel,
                    onModeChanged: { newMode in inspectorMode = newMode },
                    onSkillUpdated: {},
                    onDismiss: {
                        // Clear selection state to dismiss inspector and allow skill list to expand
                        selectedSkill = nil
                        selectedSkills.removeAll()
                        inspectorMode = .none
                    }
                )
                .navigationSplitViewColumnWidth(min: 300, ideal: 400, max: 500)
            } else {
                // Empty state when no inspector is shown - this allows the content column to expand
                VStack {
                    Image(systemName: "sidebar.right")
                        .font(.system(size: 48))
                        .foregroundColor(.secondary.opacity(0.3))
                    
                    Text("Select a skill to edit")
                        .font(.headline)
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color.white)
            }
        }
    }

    var iPhoneStack: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if sectionOrder.isEmpty { emptyStateView } else { iPhoneContentView }
            }
            .navigationTitle("Routine Editor")
            .navigationBarTitleDisplayMode(.large)
            .toolbar { editorToolbar() }
            .fixNavigationBarConstraints()
        }
        .sheet(isPresented: $showingInspector) {
            SkillInspectorPanel(
                mode: inspectorMode,
                selectedSkill: selectedSkill,
                selectedSkills: selectedSkillsArray,
                skillViewModel: skillViewModel,
                onModeChanged: { newMode in inspectorMode = newMode },
                onSkillUpdated: { showingInspector = false },
                onDismiss: {
                    // Clear selection state and dismiss inspector
                    selectedSkill = nil
                    selectedSkills.removeAll()
                    inspectorMode = .none
                    showingInspector = false
                }
            )
        }
    }
}

// MARK: - Content and Helpers

private extension UnifiedRoutineEditorView {
    var iPhoneContentView: some View {
        VStack(spacing: 0) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(sectionOrder, id: \.self) { sectionNumber in
                        SectionSelectorButton(
                            sectionNumber: sectionNumber,
                            skillCount: groupedSkills[sectionNumber]?.count ?? 0,
                            isSelected: selectedSection == sectionNumber
                        )                            {
                                selectedSection = sectionNumber
                                selectedSkill = nil
                                selectedSkills.removeAll()
                                inspectorMode = .none
                            }
                    }
                }
                .padding(.horizontal)
            }
            .padding(.vertical, 8)

            Divider()

            if let section = selectedSection {
                iPhoneSkillsPanel(for: section)
            } else {
                Text("Select a section to view skills")
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }

    func toggleSkillSelection(_ skill: Skill) {
        print("🔍 toggleSkillSelection called for skill: \(skill.name ?? "Unknown")")
        uiDebouncer.debounce {
            if selectedSkills.contains(skill.objectID) {
                selectedSkills.remove(skill.objectID)
                print("🔍 Removed skill from selection")
            } else {
                selectedSkills.insert(skill.objectID)
                print("🔍 Added skill to selection")
            }

            if selectedSkills.isEmpty {
                inspectorMode = .none
                selectedSkill = nil
                print("🔍 Selection cleared, inspectorMode: none")
            } else if selectedSkills.count == 1 {
                inspectorMode = .edit
                selectedSkill = skill
                print("🔍 Single skill selected, inspectorMode: edit, selectedSkill: \(skill.name ?? "Unknown")")
            } else {
                inspectorMode = .bulk
                selectedSkill = nil
                print("🔍 Multiple skills selected, inspectorMode: bulk")
            }
        }
    }

    func handleBulkAction(_ action: BulkAction) {
        switch action {
        case .assign:
            inspectorMode = .bulk
            if UIDevice.current.userInterfaceIdiom == .phone { showingInspector = true }
        case .move(let targetSection):
            moveSelectedSkillsToSection(targetSection)
        case .delete:
            deleteSelectedSkills()
        case .createSequence:
            // This will be handled by SkillsListPanel's sheet
            // We need to pass a state binding to show the sheet
            // For now, we'll use a notification or add state to SkillsListPanel
            break
        }
    }

    func moveSelectedSkillsToSection(_ targetSection: Int16) {
        for skill in selectedSkillsArray { skill.sectionOrder = targetSection }

        do {
            try viewContext.save()
            renumberAllSections()
            selectedSkills.removeAll()
            inspectorMode = .none
        } catch {
            print("Error moving skills: \(error)")
        }
    }

    func renumberAllSections() {
        let allSkills = routine.skills?.allObjects as? [Skill] ?? []
        let currentGroupedSkills = Dictionary(grouping: allSkills) { $0.sectionOrder }
        let sortedSections = currentGroupedSkills.keys.sorted()

        for (newIndex, oldSectionNumber) in sortedSections.enumerated() {
            let skills = currentGroupedSkills[oldSectionNumber] ?? []
            for skill in skills { skill.sectionOrder = Int16(newIndex + 1) }
        }

        do { try viewContext.save() } catch { print("Error renumbering sections: \(error)") }
    }

    func deleteSelectedSkills() {
        for skill in selectedSkillsArray { skillViewModel.deleteSkill(skill, context: viewContext) }
        renumberAllSections()
        selectedSkills.removeAll()
        inspectorMode = .none
    }

    var emptyStateView: some View {
        VStack(spacing: 24) {
            Image(systemName: "star.circle")
                .font(.system(size: 64))
                .foregroundColor(.secondary.opacity(0.7))
            emptyHeader
            emptyButtons
        }
        .padding(.vertical, 48)
        .padding(.horizontal)
    }

    private var emptyHeader: some View {
        VStack(spacing: 8) {
            Text("No skills yet")
                .font(.title2)
                .fontWeight(.semibold)
                .foregroundColor(.primary)

            Text("Add skills to build your routine")
                .font(.body)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
        }
    }

    private var emptyButtons: some View {
        VStack(spacing: 12) {
            Button(
                action: {
                    selectedSection = 1
                    showingAddSkill = true
                },
                label: {
                    Label("Add First Skill", systemImage: "plus.square.on.square")
                        .font(.headline)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 10)
                }
            )
            .buttonStyle(.borderedProminent)
            .controlSize(.regular)

            Button(
                action: {
                    selectedSection = 1
                    showingBulkAdd = true
                },
                label: {
                    Label("Bulk Add Skills", systemImage: "plus.rectangle.on.rectangle")
                        .font(.subheadline)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                }
            )
            .buttonStyle(.bordered)
            .controlSize(.regular)
        }
    }
}

// MARK: - Panels

private extension UnifiedRoutineEditorView {
    var iPadContentColumn: some View {
        let skills: [Skill] = selectedSection.flatMap { groupedSkills[$0] } ?? []
        return SkillsListPanel(
            routine: routine,
            selectedSection: selectedSection,
            skills: skills,
            selectedSkills: $selectedSkills,
            isMultiSelectMode: $isMultiSelectMode,
            onSkillSelected: { skill in
                print("🔍 Skill tapped: \(skill.name ?? "Unknown")")
                if isMultiSelectMode {
                    toggleSkillSelection(skill)
                } else {
                    selectedSkill = skill
                    selectedSkills = [skill.objectID]
                    inspectorMode = .edit
                    showingInspector = true
                    print("🔍 selectedSkill set to: \(skill.name ?? "Unknown")")
                }
            },
            onBulkAction: { action in handleBulkAction(action) }
        )
    }

    func iPhoneSkillsPanel(for section: Int16) -> some View {
        SkillsListPanel(
            routine: routine,
            selectedSection: section,
            skills: groupedSkills[section] ?? [],
            selectedSkills: $selectedSkills,
            isMultiSelectMode: $isMultiSelectMode,
            onSkillSelected: { skill in
                print("🔍 Skill tapped: \(skill.name ?? "Unknown")")
                if isMultiSelectMode {
                    toggleSkillSelection(skill)
                } else {
                    selectedSkill = skill
                    selectedSkills = [skill.objectID]
                    inspectorMode = .edit
                    showingInspector = true
                    print("🔍 selectedSkill set to: \(skill.name ?? "Unknown")")
                }
            },
            onBulkAction: { action in handleBulkAction(action) }
        )
    }
}

// MARK: - Supporting Types
// InspectorMode enum moved to Shared/SharedTypes.swift

enum BulkAction {
    case assign
    case move(Int16)
    case delete
    case createSequence
}

// MARK: - iPhone Section Selector

private struct SectionSelectorButton: View {
    let sectionNumber: Int16
    let skillCount: Int
    let isSelected: Bool
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 6) {
                Text("Section \(sectionNumber)")
                    .font(.headline)
                    .fontWeight(.semibold)
                
                HStack(spacing: 8) {
                    Label("\(skillCount)", systemImage: "star.fill")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    if skillCount > 0 {
                        Text("skills")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(isSelected ? Color.accentColor : Color.secondary.opacity(0.1))
            )
            .foregroundColor(isSelected ? .white : .primary)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(isSelected ? Color.accentColor : Color.clear, lineWidth: 2)
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Section \(sectionNumber) with \(skillCount) skills")
        .accessibilityHint(isSelected ? "Currently selected section" : "Tap to select this section")
    }
}
