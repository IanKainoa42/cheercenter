//
//  UnifiedRoutineEditorView.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import Combine
import CoreData
import Foundation
import SwiftUI
import UIKit

/// Unified routine editor that replaces FlexibleRoutineView with a single place to assign, edit, and rearrange skills/sections
/// iPad: 3-column NavigationSplitView (Sections | Skills | Inspector)
/// iPhone: Single-column with sheets/side panels
struct UnifiedRoutineEditorView: View {
    let routine: Routine
    @EnvironmentObject var skillViewModel: SkillViewModel
    @EnvironmentObject var stuntGroupViewModel: StuntGroupViewModel
    @Environment(\.managedObjectContext)
    private var viewContext

    // Selection state
    @State private var selectedSection: Int16?
    @State private var selectedSkill: Skill?
    @State private var selectedSkills: Set<Skill> = []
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
    @State private var isInitialLoad = true
    @StateObject private var scoringEngine = RoutineScoringEngine()
    @State private var isRoutineFullySetup = false

    // MARK: - Supporting Types

    /// Lightweight snapshot of skill data for background processing
    /// Extracted from Core Data objects to minimize faulting and enable off-main-thread processing
    private struct SkillSnapshot {
        let skill: Skill
        let sectionOrder: Int16
        let hasParentSequence: Bool
    }

    init(routine: Routine) {
        self.routine = routine
        self._skills = CoreDataRequestBuilder.createSkillFetchRequestWithCustomSort(for: routine)
    }

    // MARK: - Performance Optimized Computed Properties

    /// Updates cached properties asynchronously to prevent blocking the main thread
    /// Heavy operations are performed off the main thread, with UI updates on MainActor
    @MainActor
    private func updateCachedProperties() {
        // Extract value types from Core Data objects on main thread (required for Core Data access)
        // This creates a lightweight snapshot that can be processed off the main thread
        // IMPORTANT: Access properties in a way that minimizes Core Data faulting

        // Process skills in batches to avoid blocking the main thread with large datasets
        // Access only primitive properties to minimize Core Data faulting
        let skillsCount = skills.count
        let batchSize = 100  // Process 100 skills at a time

        // If there are many skills, process asynchronously in batches
        guard skillsCount > 0 else {
            groupedSkills = [:]
            sectionOrder = []
            return
        }

        // For small datasets, process immediately
        if skillsCount <= batchSize {
            let skillsSnapshot: [SkillSnapshot] = skills.map { skill in
                SkillSnapshot(
                    skill: skill,
                    sectionOrder: skill.sectionOrder,
                    hasParentSequence: skill.parentSequence != nil
                )
            }
            processSnapshot(skillsSnapshot, selectedSkills: selectedSkills)
        } else {
            // For large datasets, process in background batches
            Task.detached(priority: .userInitiated) {
                // Capture immutable values needed for batching on the main actor
                let snapshots: [SkillSnapshot] = await MainActor.run {
                    var collected: [SkillSnapshot] = []
                    for i in stride(from: 0, to: skillsCount, by: batchSize) {
                        let endIndex = min(i + batchSize, skillsCount)
                        let batch = Array(self.skills[i..<endIndex])
                        let batchSnapshots = batch.map { skill in
                            SkillSnapshot(
                                skill: skill,
                                sectionOrder: skill.sectionOrder,
                                hasParentSequence: skill.parentSequence != nil
                            )
                        }
                        collected.append(contentsOf: batchSnapshots)
                    }
                    return collected
                }

                // Process the complete snapshot off the main thread using value types
                // Then hop back to the main actor to update UI state
                await MainActor.run {
                    self.processSnapshot(snapshots, selectedSkills: self.selectedSkills)
                }
            }
        }
    }

    /// Process skill snapshot and update cached properties
    @MainActor
    private func processSnapshot(
        _ skillsSnapshot: [SkillSnapshot], selectedSkills: Set<Skill>
    ) {
        // Perform heavy computation off the main thread using value types, then update UI on main
        Task.detached(priority: .userInitiated) {
            // Filter out child skills (skills that belong to a sequence)
            let topLevelSkills = skillsSnapshot.filter { snapshot in
                !snapshot.hasParentSequence
            }

            // Group by section order using value types
            let groupedBySection = Dictionary(grouping: topLevelSkills) { snapshot in
                snapshot.sectionOrder
            }

            let sortedSectionOrder = groupedBySection.keys.sorted()

            // Hop back to main actor to map snapshots back to Core Data objects and update state
            await MainActor.run {
                // Map back to Core Data objects on main thread
                let newGroupedSkills: [Int16: [Skill]] = groupedBySection.reduce(into: [:]) {
                    result, pair in
                    let sectionOrder = pair.key
                    let skills = pair.value.map { $0.skill }
                    result[sectionOrder] = skills
                }

                if self.groupedSkills != newGroupedSkills {
                    self.groupedSkills = newGroupedSkills
                    self.sectionOrder = sortedSectionOrder
                }

                // Update selected skills array (already Skill objects, no need to map)
                if self.selectedSkillsArray != Array(selectedSkills) {
                    self.selectedSkillsArray = Array(selectedSkills)
                }

                // Update setup status
                // Check if we have skills and if they all have athletes assigned
                let allSkills = self.skills
                if allSkills.isEmpty {
                    self.isRoutineFullySetup = false
                } else {
                    let assignedCount = allSkills.filter { skill in
                        let hasAthletes = (skill.athletes?.count ?? 0) > 0
                        let hasStuntGroups = (skill.stuntGroups?.count ?? 0) > 0
                        return hasAthletes || hasStuntGroups
                    }.count
                    self.isRoutineFullySetup = (assignedCount == allSkills.count)
                }
            }
        }
    }

    var body: some View {
        baseView
            .modifier(
                SheetModifiers(
                    showingAddSkill: $showingAddSkill,
                    showingBulkAdd: $showingBulkAdd,
                    showingRoutineScoring: $showingRoutineScoring,
                    showingSectionManagement: $showingSectionManagement,
                    selectedSection: $selectedSection,
                    sectionOrder: sectionOrder,
                    groupedSkills: groupedSkills,
                    routine: routine,
                    skillViewModel: skillViewModel
                )
            )
            .modifier(
                LifecycleModifiers(
                    isInitialLoad: $isInitialLoad,
                    skillsCount: skills.count,
                    selectedSkills: selectedSkills,
                    sectionOrder: sectionOrder,
                    selectedSection: $selectedSection,
                    refreshTrigger: $refreshTrigger,
                    uiDebouncer: uiDebouncer,
                    updateCachedProperties: updateCachedProperties
                )
            )
            .onAppear {
                if let team = routine.team {
                    scoringEngine.scoreRoutine(for: team)
                }
            }
            .onChange(of: refreshTrigger) { _ in
                if let team = routine.team {
                    scoringEngine.scoreRoutine(for: team)
                }
            }
    }

    private var baseView: some View {
        Group {
            if UIDevice.current.userInterfaceIdiom == .pad {
                iPadSplitView
            } else {
                iPhoneStack
            }
        }
    }
}

// MARK: - Toolbar and Layout

extension UnifiedRoutineEditorView {
    @ToolbarContentBuilder
    fileprivate func editorToolbar() -> some ToolbarContent {
        // Leading items
        if isMultiSelectMode {
            ToolbarItem(placement: .navigationBarLeading) {
                Button("Cancel") {
                    isMultiSelectMode = false
                    selectedSkills.removeAll()
                    inspectorMode = .none
                }
                .accessibilityLabel("Exit Multi-Select Mode")
            }
        }

        // Trailing items
        ToolbarItem(placement: .navigationBarTrailing) {
            HStack {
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

                if isMultiSelectMode {
                    Button("Select All") {
                        let allSkills = selectedSection.flatMap { groupedSkills[$0] } ?? []
                        selectedSkills = Set(allSkills.map { $0 })
                    }
                    .accessibilityLabel("Select All Skills")
                }

                if !selectedSkills.isEmpty {
                    Button("Actions (\(selectedSkills.count))") {
                        showingInspector = true
                    }
                    .buttonStyle(.borderedProminent)
                    .accessibilityLabel("Bulk Actions for \(selectedSkills.count) Skills")
                }
            }
        }
    }

    fileprivate var iPadSplitView: some View {
        NavigationSplitView {
            SectionsSidebarView(
                routine: routine,
                sectionOrder: sectionOrder,
                groupedSkills: groupedSkills,
                selectedSection: $selectedSection
            ) { section in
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
                    onSkillUpdated: {
                        // Debounce to prevent blocking gestures during rapid updates
                        uiDebouncer.debounce {
                            Task { @MainActor in
                                updateCachedProperties()
                            }
                        }
                    },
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

    fileprivate var iPhoneStack: some View {
        VStack(spacing: 0) {
            if sectionOrder.isEmpty { emptyStateView } else { iPhoneContentView }
        }
        .navigationTitle("Routine Editor")
        .navigationBarTitleDisplayMode(.large)
        .toolbar { editorToolbar() }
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

extension UnifiedRoutineEditorView {
    fileprivate var iPhoneContentView: some View {
        VStack(spacing: 0) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(sectionOrder, id: \.self) { sectionNumber in
                        SectionSelectorButton(
                            sectionNumber: sectionNumber,
                            skillCount: groupedSkills[sectionNumber]?.count ?? 0,
                            isSelected: selectedSection == sectionNumber
                        ) {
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

    fileprivate func toggleSkillSelection(_ skill: Skill) {
        #if DEBUG
            AppLogger.ui(
                "toggleSkillSelection called for skill: \(skill.name ?? "Unknown")", level: .debug)
        #endif
        uiDebouncer.debounce {
            if selectedSkills.contains(skill) {
                selectedSkills.remove(skill)
            } else {
                selectedSkills.insert(skill)
            }

            if selectedSkills.isEmpty {
                inspectorMode = .none
                selectedSkill = nil
            } else if selectedSkills.count == 1 {
                inspectorMode = .edit
                selectedSkill = skill
            } else {
                inspectorMode = .bulk
                selectedSkill = nil
            }
        }
    }

    fileprivate func handleBulkAction(_ action: BulkAction) {
        switch action {
        case .assign:
            inspectorMode = .bulk
            if UIDevice.current.userInterfaceIdiom == .phone { showingInspector = true }
        case .move(let targetSection):
            moveSelectedSkillsToSection(targetSection)
        case .delete:
            deleteSelectedSkills()
        case .createSequence:
            // Feature disabled
            break
        }
    }

    fileprivate func moveSelectedSkillsToSection(_ targetSection: Int16) {
        for skill in selectedSkillsArray { skill.sectionOrder = targetSection }

        do {
            try viewContext.save()
            renumberAllSections()
            selectedSkills.removeAll()
            inspectorMode = .none
        } catch {
            AppLogger.coreData("Error moving skills: \(error.localizedDescription)", level: .error)
        }
    }

    fileprivate func renumberAllSections() {
        let allSkills = routine.skills?.allObjects as? [Skill] ?? []
        let currentGroupedSkills = Dictionary(grouping: allSkills) { $0.sectionOrder }
        let sortedSections = currentGroupedSkills.keys.sorted()

        for (newIndex, oldSectionNumber) in sortedSections.enumerated() {
            let skills = currentGroupedSkills[oldSectionNumber] ?? []
            for skill in skills { skill.sectionOrder = Int16(newIndex + 1) }
        }

        do {
            try viewContext.save()
        } catch {
            AppLogger.coreData(
                "Error renumbering sections: \(error.localizedDescription)", level: .error)
        }
    }

    fileprivate func deleteSelectedSkills() {
        for skill in selectedSkillsArray { skillViewModel.deleteSkill(skill, context: viewContext) }
        renumberAllSections()
        selectedSkills.removeAll()
        inspectorMode = .none
    }

    fileprivate var emptyStateView: some View {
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

extension UnifiedRoutineEditorView {
    fileprivate var iPadContentColumn: some View {
        let skills: [Skill] = selectedSection.flatMap { groupedSkills[$0] } ?? []
        return VStack(spacing: 0) {

            SkillsListPanel(
                routine: routine,
                selectedSection: selectedSection,
                skills: skills,
                selectedSkills: $selectedSkills,
                isMultiSelectMode: $isMultiSelectMode,
                onSkillSelected: { skill in
                    if isMultiSelectMode {
                        toggleSkillSelection(skill)
                    } else {
                        selectedSkill = skill
                        selectedSkills = [skill]
                        inspectorMode = .edit
                        showingInspector = true
                    }
                },
                onBulkAction: { action in handleBulkAction(action) },
                scoringEngine: scoringEngine,
                isRoutineFullySetup: isRoutineFullySetup
            )
        }
    }

    fileprivate func iPhoneSkillsPanel(for section: Int16) -> some View {
        SkillsListPanel(
            routine: routine,
            selectedSection: section,
            skills: groupedSkills[section] ?? [],
            selectedSkills: $selectedSkills,
            isMultiSelectMode: $isMultiSelectMode,
            onSkillSelected: { skill in
                if isMultiSelectMode {
                    toggleSkillSelection(skill)
                } else {
                    selectedSkill = skill
                    selectedSkills = [skill]
                    inspectorMode = .edit
                    showingInspector = true
                }
            },
            onBulkAction: { action in handleBulkAction(action) },
            scoringEngine: scoringEngine,
            isRoutineFullySetup: isRoutineFullySetup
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

// MARK: - View Modifiers for Type-Checker Optimization

/// Encapsulates sheet presentation logic to reduce type-checker complexity
private struct SheetModifiers: ViewModifier {
    @Binding var showingAddSkill: Bool
    @Binding var showingBulkAdd: Bool
    @Binding var showingRoutineScoring: Bool
    @Binding var showingSectionManagement: Bool
    @Binding var selectedSection: Int16?
    let sectionOrder: [Int16]
    let groupedSkills: [Int16: [Skill]]
    let routine: Routine
    let skillViewModel: SkillViewModel

    func body(content: Content) -> some View {
        content
            .sheet(isPresented: $showingAddSkill) {
                if let section = selectedSection {
                    AddSkillView(
                        routine: routine,
                        sectionName: "Section \(section)",
                        sectionNumber: section
                    )
                    .environmentObject(skillViewModel)
                }
            }
            .sheet(isPresented: $showingBulkAdd) {
                if let section = selectedSection {
                    BulkAddSkillsView(
                        routine: routine,
                        sectionName: "Section \(section)",
                        sectionNumber: section
                    )
                    .environmentObject(skillViewModel)
                }
            }
            .sheet(isPresented: $showingRoutineScoring) {
                if let team = routine.team {
                    RoutineScoringView(team: team)
                        .environmentObject(skillViewModel)
                }
            }
            .sheet(isPresented: $showingSectionManagement) {
                NavigationStack {
                    SectionsSidebarView(
                        routine: routine,
                        sectionOrder: sectionOrder,
                        groupedSkills: groupedSkills,
                        selectedSection: $selectedSection,
                        onSectionSelected: { section in
                            selectedSection = section
                            showingSectionManagement = false
                        }
                    )
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Done") { showingSectionManagement = false }
                        }
                    }
                }
            }
    }
}

/// Encapsulates lifecycle event handlers to reduce type-checker complexity
private struct LifecycleModifiers: ViewModifier {
    @Binding var isInitialLoad: Bool
    let skillsCount: Int
    let selectedSkills: Set<Skill>
    let sectionOrder: [Int16]
    @Binding var selectedSection: Int16?
    @Binding var refreshTrigger: UUID
    let uiDebouncer: Debouncer
    let updateCachedProperties: () -> Void

    func body(content: Content) -> some View {
        content
            .onAppear {
                // Delay initial load to prevent blocking gesture recognition
                if isInitialLoad {
                    isInitialLoad = false
                    Task { @MainActor in
                        try? await Task.sleep(nanoseconds: 50_000_000)  // 50ms delay
                        updateCachedProperties()
                    }
                }
            }
            .onChange(of: skillsCount) { newCount in
                // #region agent log
                let logPath = "/Users/ianrichardson/Projects/CheerCenter/.cursor/debug.log"
                let logEntry = "{\"location\":\"UnifiedRoutineEditorView.swift:onChange(skillsCount)\",\"message\":\"Skills count changed in RoutineTab\",\"data\":{\"newCount\":\(newCount)},\"timestamp\":\(Date().timeIntervalSince1970 * 1000),\"sessionId\":\"debug-session\",\"hypothesisId\":\"H1\"}\n"
                if let data = logEntry.data(using: .utf8), let handle = FileHandle(forWritingAtPath: logPath) { handle.seekToEndOfFile(); handle.write(data); handle.closeFile() } else { FileManager.default.createFile(atPath: logPath, contents: logEntry.data(using: .utf8), attributes: nil) }
                // #endregion
                // Debounce rapid changes to prevent gesture blocking
                uiDebouncer.debounce {
                    Task { @MainActor in
                        updateCachedProperties()
                    }
                }
            }
            .onChange(of: selectedSkills) { _ in
                // Debounce rapid selection changes
                uiDebouncer.debounce {
                    Task { @MainActor in
                        updateCachedProperties()
                    }
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: .skillAssignmentChanged)) { _ in
                // #region agent log
                let logPath = "/Users/ianrichardson/Projects/CheerCenter/.cursor/debug.log"
                let logEntry = "{\"location\":\"UnifiedRoutineEditorView.swift:onReceive(skillAssignmentChanged)\",\"message\":\"skillAssignmentChanged notification received in RoutineTab\",\"data\":{},\"timestamp\":\(Date().timeIntervalSince1970 * 1000),\"sessionId\":\"debug-session\",\"hypothesisId\":\"H3\"}\n"
                if let data = logEntry.data(using: .utf8), let handle = FileHandle(forWritingAtPath: logPath) { handle.seekToEndOfFile(); handle.write(data); handle.closeFile() } else { FileManager.default.createFile(atPath: logPath, contents: logEntry.data(using: .utf8), attributes: nil) }
                // #endregion
                // Force refresh when skill assignments change
                refreshTrigger = UUID()
                uiDebouncer.debounce {
                    Task { @MainActor in
                        updateCachedProperties()
                    }
                }
            }
            .onAppear {
                // Select first section by default
                if selectedSection == nil && !sectionOrder.isEmpty {
                    selectedSection = sectionOrder.first
                }
            }
            .onChange(of: sectionOrder) { newOrder in
                if selectedSection == nil && !newOrder.isEmpty {
                    selectedSection = newOrder.first
                }
            }
    }
}
