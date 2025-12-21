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
    var viewContext

    // Selection state
    @State var selectedSection: Int16?
    @State var selectedSkill: Skill?
    @State var selectedSkills: Set<Skill> = []
    @State var isMultiSelectMode = false

    // Inspector state
    @State var inspectorMode: InspectorMode = .none
    @State var showingInspector = false

    // Sheet states
    @State var showingAddSkill = false
    @State var showingBulkAdd = false
    @State var showingRoutineScoring = false
    @State var showingSectionManagement = false

    // Performance optimization
    let uiDebouncer = Debouncer.shared

    @FetchRequest var skills: FetchedResults<Skill>

    // Cached computed properties for better performance
    @State var groupedSkills: [Int16: [Skill]] = [:]
    @State var sectionOrder: [Int16] = []
    @State var selectedSkillsArray: [Skill] = []
    @State var refreshTrigger = UUID()
    @State var isInitialLoad = true
    @StateObject var scoringEngine = RoutineScoringEngine()
    @State var isRoutineFullySetup = false

    // MARK: - Supporting Types
    // SkillSnapshot struct moved to UnifiedRoutineEditorView+State.swift

    init(routine: Routine) {
        self.routine = routine
        self._skills = CoreDataRequestBuilder.createSkillFetchRequestWithCustomSort(for: routine)
    }

    // MARK: - State Management
    // updateCachedProperties() and processSnapshot() moved to UnifiedRoutineEditorView+State.swift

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
// Helper methods, panels, and supporting types moved to UnifiedRoutineEditorView+Helpers.swift

// MARK: - View Modifiers
// SheetModifiers and LifecycleModifiers moved to UnifiedRoutineEditorView+Sheets.swift
