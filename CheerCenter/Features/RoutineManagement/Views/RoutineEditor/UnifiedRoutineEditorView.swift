import Combine
import CoreData
import Foundation
import SwiftUI
import SwiftIanKit
import CheerRulesKit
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
    @State var showingBulkAddConfirmation = false
    @State var showingLegend = false
    @State var showingSectionPicker = false
    @State var showingBulkDeleteConfirmation = false
    @State private var columnVisibility: NavigationSplitViewVisibility = .all

    // Performance optimization
    let uiDebouncer = Debouncer()

    @FetchRequest var skills: FetchedResults<Skill>

    // Cached computed properties for better performance
    @State var groupedSkills: [Int16: [Skill]] = [:]
    @State var sectionOrder: [Int16] = []
    @State var selectedSkillsArray: [Skill] = []
    @State var refreshTrigger = UUID()
    @State var isInitialLoad = true
    @EnvironmentObject var workspaceViewModel: TeamWorkspaceViewModel
    @State var isRoutineFullySetup = false
    @State var expandedSections: Set<Int16> = []

    var scoringEngine: RoutineScoringEngine {
        workspaceViewModel.scoringEngine
    }

    // MARK: - Supporting Types
    // SkillSnapshot struct moved to UnifiedRoutineEditorView+State.swift

    init(routine: Routine) {
        self.routine = routine
        self._skills = FetchRequest(
            fetchRequest: CoreDataRequestBuilder.createSkillFetchRequest(for: routine))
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
                    skillViewModel: skillViewModel,
                    stuntGroupViewModel: stuntGroupViewModel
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
            .sheet(isPresented: $showingLegend) {
                RoutineVisualLegendView()
            }
            .alert("Delete Skills", isPresented: $showingBulkDeleteConfirmation) {
                Button("Cancel", role: .cancel) {}
                Button("Delete \(selectedSkillsArray.count) Skills", role: .destructive) {
                    deleteSelectedSkills()
                }
            } message: {
                Text(
                    "Are you sure you want to delete \(selectedSkillsArray.count) selected skill\(selectedSkillsArray.count == 1 ? "" : "s")? This cannot be undone."
                )
            }
    }

    @Environment(\.horizontalSizeClass) var horizontalSizeClass

    private var baseView: some View {
        VStack(spacing: 0) {
            Group {
                if horizontalSizeClass == .regular {
                    iPadSplitView
                } else {
                    iPhoneStack
                }
            }
        }
        .confirmationDialog("Add Skills to Section", isPresented: $showingSectionPicker) {
            ForEach(sectionOrder, id: \.self) { section in
                Button("Section \(section)") {
                    selectedSection = section
                    showingBulkAdd = true
                }
            }
            Button("Cancel", role: .cancel) {}
        }
    }
}

// MARK: - Toolbar and Layout

extension UnifiedRoutineEditorView {
    @ToolbarContentBuilder
    fileprivate func editorToolbar() -> some ToolbarContent {
        // Leading items

        // Trailing items - each as a separate ToolbarItem to avoid Auto Layout constraint conflicts
        if isMultiSelectMode {
            ToolbarItem(placement: .primaryAction) {
                Button("Cancel") {
                    isMultiSelectMode = false
                    selectedSkills.removeAll()
                    inspectorMode = .none
                }
                .accessibilityLabel("Exit Multi-Select Mode")
            }
        }
        ToolbarItem(placement: .primaryAction) {
            Button(action: { showingLegend = true }) {
                Image(systemName: "questionmark.circle")
            }
            .accessibilityLabel("Help & Legend")
        }

        ToolbarItem(placement: .primaryAction) {
            Button(action: {
                if sectionOrder.count <= 1 {
                    selectedSection = sectionOrder.first ?? 1
                    showingBulkAdd = true
                } else {
                    showingSectionPicker = true
                }
            }) {
                Image(systemName: "plus")
                    .font(.body.weight(.semibold))
            }
            .accessibilityLabel("Add Skills")
        }

        if isMultiSelectMode {
            ToolbarItem(placement: .primaryAction) {
                BulkSelectionButton(
                    isSelectedAll: false, // in this context it acts as "Select All"
                    action: {
                        let allSkills = selectedSection.flatMap { groupedSkills[$0] } ?? []
                        selectedSkills = Set(allSkills)
                    }
                )
                .accessibilityLabel("Select All Skills")
            }
        }

        if !selectedSkills.isEmpty {
            ToolbarItem(placement: .primaryAction) {
                Button("Actions (\(selectedSkills.count))") {
                    showingInspector = true
                }
                .buttonStyle(.borderedProminent)
                .accessibilityLabel("Bulk Actions for \(selectedSkills.count) Skills")
            }
        }
    }

    fileprivate var iPadSplitView: some View {
        NavigationSplitView(columnVisibility: $columnVisibility) {
            // Tree view as primary sidebar with all sections and skills
            RoutineTreeView(
                routine: routine,
                sectionOrder: sectionOrder,
                groupedSkills: groupedSkills,
                expandedSections: $expandedSections,
                selectedSkills: $selectedSkills,
                isMultiSelectMode: $isMultiSelectMode,
                scoringEngine: scoringEngine,
                isRoutineFullySetup: isRoutineFullySetup,
                onSkillSelected: { skill in
                    if isMultiSelectMode {
                        toggleSkillSelection(skill)
                    } else {
                        selectedSkill = skill
                        selectedSkills = [skill]
                        inspectorMode = .edit
                    }
                },
                onBulkAction: { action in handleBulkAction(action) }
            )
            .toolbar { editorToolbar() }
            .onAppear {
                if expandedSections.isEmpty, let firstSection = sectionOrder.first {
                    expandedSections = [firstSection]
                }
            }
            .navigationSplitViewColumnWidth(min: 320, ideal: 400, max: 500)
        } detail: {
            if inspectorMode != .none {
                SkillInspectorPanel(
                    mode: inspectorMode,
                    selectedSkill: selectedSkill,
                    selectedSkills: selectedSkillsArray,
                    skillViewModel: skillViewModel,
                    onModeChanged: { newMode in inspectorMode = newMode },
                    onSkillUpdated: {
                        uiDebouncer.debounce {
                            Task { @MainActor in
                                updateCachedProperties()
                            }
                        }
                    },
                    onDismiss: {
                        selectedSkill = nil
                        selectedSkills.removeAll()
                        inspectorMode = .none
                    }
                )
                .navigationSplitViewColumnWidth(min: 300, ideal: 400, max: 500)
            } else {
                RoutineHeatMapView(
                    sectionOrder: sectionOrder,
                    groupedSkills: groupedSkills,
                    skillViewModel: skillViewModel,
                    onSkillTapped: { skill in
                        selectedSkill = skill
                        selectedSkills = [skill]
                        inspectorMode = .edit
                    }
                )
                .background(Color(uiColor: .systemBackground))
            }
        }
        .alert("Bulk Add Skills", isPresented: $showingBulkAddConfirmation) {
            Button("Cancel", role: .cancel) {}
            Button("Continue") {
                if sectionOrder.count <= 1 {
                    selectedSection = sectionOrder.first ?? 1
                    showingBulkAdd = true
                } else {
                    showingSectionPicker = true
                }
            }
        } message: {
            Text("This allows adding multiple skills at once. Continue?")
        }
    }

    fileprivate var iPhoneStack: some View {
        VStack(spacing: 0) {
            if sectionOrder.isEmpty { emptyStateView } else { iPhoneContentView }
        }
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
        .alert("Bulk Add Skills", isPresented: $showingBulkAddConfirmation) {
            Button("Cancel", role: .cancel) {}
            Button("Continue") {
                if sectionOrder.count <= 1 {
                    selectedSection = sectionOrder.first ?? 1
                    showingBulkAdd = true
                } else {
                    showingSectionPicker = true
                }
            }
        } message: {
            Text("This allows adding multiple skills at once. Continue?")
        }
    }
}

// MARK: - Content and Helpers
// Helper methods, panels, and supporting types moved to UnifiedRoutineEditorView+Helpers.swift

// MARK: - View Modifiers
// SheetModifiers and LifecycleModifiers moved to UnifiedRoutineEditorView+Sheets.swift
