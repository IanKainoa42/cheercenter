import CoreData
import SwiftUI
import UIKit

/// A unified view for selecting and adding skills to a routine
/// Replaces AddSkillView and BulkAddSkillsView
struct UnifiedSkillPickerView: View {
    // MARK: - Types

    enum PickerMode {
        case addToRoutine(Routine, String, Int16) // routine, sectionName, sectionNumber
        case selection(Binding<String>) // return skill name
        case onSelection((OfficialSkill) -> Void) // perform action on selection
    }

    enum SelectionMode {
        case single  // Tap to add immediately (legacy AddSkillView behavior)
        case multi  // Select multiple and add at once (legacy BulkAddSkillsView behavior)
    }

    // MARK: - Properties

    let mode: PickerMode
    let selectionMode: SelectionMode
    let providedRoutineSkillNames: Set<String>

    @EnvironmentObject var skillViewModel: SkillViewModel
    @StateObject private var pickerViewModel: OfficialSkillPickerViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext

    @State private var showingSuccessBanner = false
    @State private var lastAddedSkillName = ""
    @State private var showingSaveConfirmation = false

    // MARK: - Initialization

    // Legacy initializer for Add to Routine mode
    init(
        routine: Routine,
        sectionName: String,
        sectionNumber: Int16,
        selectionMode: SelectionMode = .single,
        filterToStuntSkillsOnly: Bool = false
    ) {
        self.mode = .addToRoutine(routine, sectionName, sectionNumber)
        self.selectionMode = selectionMode
        self.providedRoutineSkillNames = []

        // Initialize ViewModel with configuration
        let viewModel = OfficialSkillPickerViewModel(teamLevel: Int(routine.team?.level ?? 1))
        viewModel.isStuntOnlyMode = filterToStuntSkillsOnly
        self._pickerViewModel = StateObject(wrappedValue: viewModel)
    }

    // New initializer for generic selection
    init(
        mode: PickerMode,
        teamLevel: Int,
        selectionMode: SelectionMode = .single,
        initialFilters: SkillFilterOptions? = nil,
        lockedFilters: Set<SkillFilterOptions.FilterType> = [],
        groupingStrategy: OfficialSkillPickerViewModel.GroupingStrategy = .category,
        routineSkillNames: Set<String> = []
    ) {
        self.mode = mode
        self.selectionMode = selectionMode
        self.providedRoutineSkillNames = routineSkillNames

        // Initialize ViewModel
        let viewModel = OfficialSkillPickerViewModel(teamLevel: teamLevel)
        if let initialFilters = initialFilters {
            viewModel.filterOptions = initialFilters
        }
        viewModel.lockedFilterOptions = lockedFilters
        viewModel.groupingStrategy = groupingStrategy
        self._pickerViewModel = StateObject(wrappedValue: viewModel)
    }

    // MARK: - Computed Properties

    private var routineSkillNames: Set<String> {
        var names = providedRoutineSkillNames
        if case .addToRoutine(let routine, _, _) = mode {
            guard let skills = routine.skills?.allObjects as? [Skill] else { return names }
            let routineNames = Set(skills.compactMap { $0.name })
            names.formUnion(routineNames)
        }
        return names
    }

    private var selectedSkillsCount: Int {
        pickerViewModel.selectedSkills.count
    }

    private var navigationTitle: String {
        switch mode {
        case .addToRoutine(_, let sectionName, _):
            if selectionMode == .multi {
                return "Bulk Add to \(sectionName)"
            } else {
                return "Add Skill to \(sectionName)"
            }
        case .selection, .onSelection:
            return "Select Skill"
        }
    }

    // MARK: - Body

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Filter UI (Both modes)
                SkillFilterView(
                    filterOptions: $pickerViewModel.filterOptions,
                    lockedFilters: pickerViewModel.lockedFilterOptions
                )
                .background(AppConfiguration.Colors.background)
                .padding(.horizontal)

                Divider()

                ZStack {
                    skillsList

                    // Success banner for Single mode
                    if selectionMode == .single && showingSuccessBanner {
                        successBanner
                    }
                }

                // Footer for Multi mode
                if selectionMode == .multi && !pickerViewModel.selectedSkills.isEmpty {
                    selectionFooter
                }
            }
            .navigationTitle(navigationTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                toolbarContent
            }
            .searchable(text: $pickerViewModel.searchText, prompt: "Search skills...")
            .task {
                await pickerViewModel.loadSkills()
                // Update routine skills for prioritization
                pickerViewModel.updateRoutineSkills(routineSkillNames)
            }
            // Alert for Multi mode
            .alert("Add \(selectedSkillsCount) Skills?", isPresented: $showingSaveConfirmation) {
                Button("Cancel", role: .cancel) {}
                Button("Add All", role: .destructive) {
                    addSelectedSkills()
                    dismiss()
                }
            } message: {
                if case .addToRoutine(_, let sectionName, _) = mode {
                    Text("This will add \(selectedSkillsCount) skills to \(sectionName).")
                } else {
                    Text("This will select \(selectedSkillsCount) skills.")
                }
            }
        }
    }

    // MARK: - Views

    @ViewBuilder
    private var skillsList: some View {
        if pickerViewModel.isLoading {
            loadingView
        } else if pickerViewModel.filteredSkills.isEmpty {
            emptyStateView
        } else {
            List {
                // "Select All" Option for Multi mode
                if selectionMode == .multi {
                    SwiftUI.Section {
                        HStack {
                            Button {
                                pickerViewModel.selectAll(in: nil)
                            } label: {
                                Label(
                                    "Select All (\(pickerViewModel.filteredSkills.count))",
                                    systemImage: "checkmark.circle")
                            }

                            Spacer()

                            if !pickerViewModel.selectedSkills.isEmpty {
                                Text("\(selectedSkillsCount) selected")
                                    .font(.caption)
                                    .foregroundColor(AppConfiguration.Colors.secondaryText)
                            }
                        }
                    }
                }

                ForEach(pickerViewModel.groupedSkills, id: \.category) { group in
                    SwiftUI.Section {
                        ForEach(group.skills, id: \.id) { skill in
                            skillRow(for: skill)
                        }
                    } header: {
                        if selectionMode == .multi {
                            HStack {
                                Text(group.category)
                                    .foregroundColor(
                                        SkillCategoryConstants.color(for: group.category))
                                Spacer()
                                Button("Select All") {
                                    pickerViewModel.selectAll(in: group.category)
                                }
                                .font(.caption)
                                .textCase(nil)
                                .foregroundColor(SkillCategoryConstants.color(for: group.category))
                            }
                        } else {
                            Text(group.category)
                                .foregroundColor(SkillCategoryConstants.color(for: group.category))
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
        }
    }

    @ViewBuilder
    private func skillRow(for skill: OfficialSkill) -> some View {
        if selectionMode == .single {
            // Single Mode Row (Button with + icon)
            Button(action: {
                switch mode {
                case .selection(let binding):
                    binding.wrappedValue = skill.name
                    dismiss()
                case .onSelection(let action):
                    action(skill)
                case .addToRoutine:
                    addSingleSkill(skill)
                }
            }) {
                HStack(alignment: .top, spacing: 12) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(skill.name)
                            .font(.body)
                            .fontWeight(.medium)
                            .foregroundColor(AppConfiguration.Colors.text)
                            .multilineTextAlignment(.leading)

                        HStack(spacing: 8) {
                            DifficultyBadge(difficulty: skill.difficulty)

                            if routineSkillNames.contains(skill.name) {
                                Text("IN ROUTINE")
                                    .font(.caption2)
                                    .fontWeight(.bold)
                                    .padding(.horizontal, 4)
                                    .padding(.vertical, 2)
                                    .background(AppConfiguration.Colors.success)
                                    .foregroundColor(.white)
                                    .cornerRadius(AppConfiguration.UI.smallCornerRadius)
                            }

                            if skill.isSequence {
                                Label("Sequence", systemImage: "link")
                                    .font(.caption2)
                                    .foregroundColor(AppConfiguration.Colors.secondaryText)
                            }
                        }
                    }

                    Spacer()

                    if case .addToRoutine = mode {
                        Image(systemName: "plus.circle.fill")
                            .foregroundColor(AppConfiguration.Colors.primary)
                            .imageScale(.large)
                    }
                }
                .padding(.vertical, 4)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Add \(skill.name), \(skill.difficulty)")
        } else {
            // Multi Mode Row (Selectable with checkmark)
            SelectableSkillRow(
                skill: skill,
                isSelected: pickerViewModel.selectedSkills.contains(skill.id)
            ) {
                pickerViewModel.toggleSelection(skill)
            }
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
            .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
        }
    }

    private var loadingView: some View {
        VStack(spacing: AppConfiguration.UI.mediumPadding) {
            ProgressView()
                .scaleEffect(1.5)
            Text("Loading Level \(pickerViewModel.teamLevel) Skills...")
                .font(.subheadline)
                .foregroundColor(AppConfiguration.Colors.secondaryText)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var emptyStateView: some View {
        EmptyStateView(
            systemImage: "magnifyingglass",
            title: pickerViewModel.searchText.isEmpty ? "No Skills Available" : "No Results",
            message: pickerViewModel.searchText.isEmpty
                ? "No skills found for Level \(pickerViewModel.teamLevel)"
                : "Try a different search term"
        )
        .frame(maxHeight: .infinity)
    }

    private var successBanner: some View {
        VStack {
            HStack {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundColor(AppConfiguration.Colors.success)
                Text("Added: \(lastAddedSkillName)")
                    .fontWeight(.medium)
            }
            .padding()
            .background(AppConfiguration.Colors.background)
            .cornerRadius(AppConfiguration.UI.mediumCornerRadius)
            .shadow(
                color: AppConfiguration.UI.Shadow.color,
                radius: AppConfiguration.UI.Shadow.largeRadius,
                x: AppConfiguration.UI.Shadow.largeX,
                y: AppConfiguration.UI.Shadow.largeY
            )
            .padding()
            Spacer()
        }
        .transition(.move(edge: .top).combined(with: .opacity))
    }

    private var selectionFooter: some View {
        VStack(spacing: AppConfiguration.UI.mediumPadding) {
            // Selected count
            HStack {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundColor(AppConfiguration.Colors.primary)
                Text("\(selectedSkillsCount) skills selected")
                    .fontWeight(.medium)
                Spacer()
            }
            .padding(.horizontal)

            // Add button
            Button {
                showingSaveConfirmation = true
            } label: {
                HStack {
                    Image(systemName: "plus.circle.fill")
                    Text("Add \(selectedSkillsCount) Skills to Section")
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(AppConfiguration.Colors.primary)
                .foregroundColor(.white)
                .cornerRadius(AppConfiguration.UI.mediumCornerRadius)
                .fontWeight(.semibold)
            }
            .padding(.horizontal)
        }
        .padding(.vertical, AppConfiguration.UI.cardPadding)
        .background(AppConfiguration.Colors.secondaryBackground)
        .shadow(
            color: AppConfiguration.UI.Shadow.color,
            radius: AppConfiguration.UI.Shadow.largeRadius,
            x: AppConfiguration.UI.Shadow.largeX,
            y: -AppConfiguration.UI.Shadow.largeY
        )
    }

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            if !(selectionMode == .single && !lastAddedSkillName.isEmpty) {
                Button("Cancel") {
                    dismiss()
                }
            }
        }

        ToolbarItem(placement: .confirmationAction) {
            if selectionMode == .single && !lastAddedSkillName.isEmpty {
                Button("Done") {
                    dismiss()
                }
                .fontWeight(.bold)
            }
        }

        ToolbarItem(placement: .navigationBarTrailing) {
            if pickerViewModel.isLoading {
                ProgressView()
            } else if case .selection(let binding) = mode {
                Button("Clear") {
                    binding.wrappedValue = ""
                    dismiss()
                }
            } else if case .onSelection = mode {
                // No specific trailing action for onSelection mode
            } else if selectionMode == .multi && !pickerViewModel.selectedSkills.isEmpty {
                Button("Clear All") {
                    withAnimation {
                        pickerViewModel.clearSelection()
                    }
                }
                .foregroundColor(AppConfiguration.Colors.error)
            }
        }
    }

    // MARK: - Actions

    private func addSingleSkill(_ skill: OfficialSkill) {
        let generator = UIImpactFeedbackGenerator(style: .medium)
        generator.impactOccurred()
        addSkillToRoutine(skill)
        showSuccessFeedback(for: skill.name)
    }

    private func addSelectedSkills() {
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)

        let skillsToAdd = pickerViewModel.allSkills.filter {
            pickerViewModel.selectedSkills.contains($0.id)
        }

        for skill in skillsToAdd {
            addSkillToRoutine(skill)
        }
    }

    private func addSkillToRoutine(_ skill: OfficialSkill) {
        guard case .addToRoutine(let routine, let sectionName, let sectionNumber) = mode else { return }

        let skillService = SkillManagementService(context: viewContext)

        if skill.isSequence, let sequenceSkills = skill.sequenceSkills {
            _ = skillService.addSkill(
                to: routine,
                name: skill.name,
                difficulty: skill.difficulty,
                sectionName: sectionName,
                sectionNumber: sectionNumber,
                isSequence: true,
                sequenceSkills: sequenceSkills,
                categoryName: skill.category
            )
        } else {
            _ = skillService.addSkill(
                to: routine,
                name: skill.name,
                difficulty: skill.difficulty,
                sectionName: sectionName,
                sectionNumber: sectionNumber,
                categoryName: skill.category
            )
        }

        // Notify observers that skill assignments have changed (triggers scoring update)
        NotificationCenter.default.post(name: .skillAssignmentChanged, object: nil)
    }

    private func showSuccessFeedback(for skillName: String) {
        lastAddedSkillName = skillName
        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
            showingSuccessBanner = true
        }

        // Auto-hide after 1.5 seconds
        Task {
            try? await Task.sleep(nanoseconds: 1_500_000_000)  // 1.5s
            withAnimation {
                showingSuccessBanner = false
            }
        }
    }
}

// MARK: - Selectable Skill Row (Helper)

private struct SelectableSkillRow: View {
    let skill: OfficialSkill
    let isSelected: Bool
    let onToggle: () -> Void

    var body: some View {
        Button(action: onToggle) {
            HStack(spacing: 16) {
                // Selection Indicator
                ZStack {
                    if isSelected {
                        Circle()
                            .fill(AppConfiguration.Colors.primary)
                            .frame(width: 24, height: 24)

                        Image(systemName: "checkmark")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(.white)
                    } else {
                        Circle()
                            .strokeBorder(AppConfiguration.Colors.secondaryText.opacity(0.3), lineWidth: 2)
                            .frame(width: 24, height: 24)
                    }
                }
                .frame(width: 24, height: 24)

                VStack(alignment: .leading, spacing: 6) {
                    Text(skill.name)
                        .font(.body)
                        .fontWeight(isSelected ? .semibold : .medium)
                        .foregroundColor(isSelected ? AppConfiguration.Colors.text : AppConfiguration.Colors.text)
                        .multilineTextAlignment(.leading)

                    HStack(spacing: 8) {
                        DifficultyBadge(difficulty: skill.difficulty)

                        if skill.isSequence {
                            Label("Sequence", systemImage: "link")
                                .font(.caption2)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(AppConfiguration.Colors.secondaryText.opacity(0.1))
                                .cornerRadius(AppConfiguration.UI.smallCornerRadius / 2)
                        }
                    }
                }

                Spacer()
            }
            .padding(AppConfiguration.UI.cardPadding)
            .background(
                RoundedRectangle(cornerRadius: AppConfiguration.UI.mediumCornerRadius)
                    .fill(
                        isSelected
                            ? AppConfiguration.Colors.primary.opacity(0.1)
                            : AppConfiguration.Colors.secondaryBackground)
            )
            .overlay(
                RoundedRectangle(cornerRadius: AppConfiguration.UI.mediumCornerRadius)
                    .stroke(isSelected ? AppConfiguration.Colors.primary : Color.clear, lineWidth: 2)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    let context = PersistenceController.shared.container.viewContext
    let routine = Routine(context: context)
    routine.id = UUID()
    routine.createdDate = Date()

    return UnifiedSkillPickerView(
        routine: routine,
        sectionName: "Opening",
        sectionNumber: 1,
        selectionMode: .single
    )
    .environment(\.managedObjectContext, context)
    .environmentObject(SkillViewModel())
}
