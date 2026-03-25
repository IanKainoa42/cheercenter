//
//  AddAthleteView.swift
//  CheerCenter
//
//  Created by Ian Richardson
//

import CoreData
import SwiftUI

struct AddAthleteView: View {
    let team: Team
    let existingAthlete: Athlete?
    let onSave: () -> Void
    let onCancel: () -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext

    // Edit Mode
    enum AddMode {
        case single
        case bulk
    }
    @State private var addMode: AddMode = .single

    // Form fields (Single)
    @State private var firstName = ""
    @State private var lastName = ""

    // Form fields (Bulk)
    @State private var bulkCount = 5
    @State private var bulkPrefix = ""
    @State private var bulkStartNumber = 1

    @State private var isLoading = false
    @State private var errorMessage: String?

    // Routine assignment
    @State private var isRoutineAssignmentExpanded = false
    @State private var selectedSkillAssignments: [UUID: StuntRole?] = [:]

    @FocusState private var focusedField: FocusedField?

    enum FocusedField {
        case firstName
        case lastName
        case bulkPrefix
    }

    private func isNameValid(_ name: String) -> Bool {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return false }

        let forbidden = ["athlete", "new athlete"]
        return !forbidden.contains(trimmed.lowercased())
    }

    /// Returns an inline validation error for the first name field, or nil if valid.
    private var firstNameError: String? {
        guard !firstName.isEmpty else { return nil } // Don't show error before user types
        if let error = ValidationUtils.validateNotEmpty(firstName, fieldName: "First name") {
            return error
        }
        if !isNameValid(firstName) {
            return "Please enter a real name"
        }
        return nil
    }

    /// Returns an inline validation error for the last name field, or nil if valid.
    private var lastNameError: String? {
        guard !lastName.isEmpty else { return nil }
        if let error = ValidationUtils.validateNotEmpty(lastName, fieldName: "Last name") {
            return error
        }
        if !isNameValid(lastName) {
            return "Please enter a real name"
        }
        return nil
    }

    var canSubmit: Bool {
        if isLoading { return false }
        switch addMode {
        case .single:
            return ValidationUtils.validateNotEmpty(firstName, fieldName: "First name") == nil
                && ValidationUtils.validateNotEmpty(lastName, fieldName: "Last name") == nil
                && isNameValid(firstName) && isNameValid(lastName)
        case .bulk:
            return bulkCount > 0 && isNameValid(bulkPrefix)
        }
    }

    var title: String {
        if existingAthlete != nil { return "Edit Athlete" }
        return addMode == .single ? "New Athlete" : "Bulk Add Athletes"
    }

    /// Returns the routine for this team, if available
    private var routine: Routine? {
        team.routine
    }

    /// Returns skills from the routine, grouped by section
    private var routineSkills: [Skill] {
        guard let routine = routine else { return [] }
        let skills = routine.skills?.allObjects as? [Skill] ?? []
        return skills.sorted { $0.sectionOrder < $1.sectionOrder }
    }

    /// Groups skills by section name
    private var skillsBySection: [(sectionName: String, skills: [Skill])] {
        let grouped = Dictionary(grouping: routineSkills) { $0.sectionName ?? "Section 1" }
        return grouped.map {
            (sectionName: $0.key, skills: $0.value.sorted { $0.sectionOrder < $1.sectionOrder })
        }
        .sorted { lhs, rhs in
            let lhsOrder = lhs.skills.first?.sectionOrder ?? 0
            let rhsOrder = rhs.skills.first?.sectionOrder ?? 0
            return lhsOrder < rhsOrder
        }
    }

    init(
        team: Team, existingAthlete: Athlete? = nil, onSave: @escaping () -> Void = {},
        onCancel: @escaping () -> Void = {}
    ) {
        self.team = team
        self.existingAthlete = existingAthlete
        self.onSave = onSave
        self.onCancel = onCancel
    }

    var body: some View {
        ModalFormContainer(
            title: title,
            primaryButtonTitle: addMode == .single ? (existingAthlete == nil ? "Create Athlete" : "Update Athlete") : "Add \(bulkCount) Athletes",
            primaryButtonDisabled: !canSubmit,
            leadingAction: {
                resetForm()
                onCancel()
                dismiss()
            },
            errorMessage: errorMessage,
            isProcessing: isLoading,
            primaryAction: {
                Task {
                    if addMode == .single {
                        await saveAthlete()
                    } else {
                        await saveBulkAthletes()
                    }
                }
            }
        ) {
            if existingAthlete == nil {
                modePicker
            }

            if addMode == .single {
                // Name Section
                nameSection

                // Routine Assignment Section
                if !routineSkills.isEmpty {
                    routineAssignmentSection
                }
            } else {
                bulkAddSection
            }
        }
        .onAppear {
            loadExistingData()
            if existingAthlete == nil {
                calculateNextAthleteNumber()
            }
        }
        .task {
            // Delay focus to allow view transition to complete
            try? await Task.sleep(nanoseconds: 500_000_000)
            if existingAthlete == nil {
                focusedField = addMode == .single ? .firstName : .bulkPrefix
            } else {
                focusedField = .firstName
            }
        }
        .onChange(of: addMode) {
            errorMessage = nil
            if addMode == .bulk {
                calculateNextAthleteNumber()
            }
        }
    }

    // MARK: - Form Sections

    private var modePicker: some View {
        Picker("Mode", selection: $addMode) {
            Text("Single").tag(AddMode.single)
            Text("Bulk Add").tag(AddMode.bulk)
        }
        .pickerStyle(.segmented)
        .padding(.vertical, 8)
    }

    private var nameSection: some View {
        SwiftUI.Section {
            VStack(spacing: 16) {
                // First Name
                VStack(alignment: .leading, spacing: 6) {
                    Text("First Name *")
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundColor(.secondary)

                    HStack {
                        TextField("Enter first name", text: $firstName)
                            .textContentType(.givenName)
                            .textInputAutocapitalization(.words)
                            .autocorrectionDisabled()
                            .submitLabel(.next)
                            .focused($focusedField, equals: .firstName)
                            .onSubmit {
                                focusedField = .lastName
                            }

                        if !firstName.isEmpty {
                            ClearButton(
                                action: { firstName = "" },
                                accessibilityLabel: "Clear first name"
                            )
                        }
                    }
                    .padding(AppConfiguration.UI.mediumPadding)
                    .background(AppConfiguration.Colors.tertiaryBackground)
                    .cornerRadius(AppConfiguration.UI.mediumCornerRadius)

                    if let error = firstNameError {
                        Text(error)
                            .font(.caption)
                            .foregroundColor(AppConfiguration.Colors.error)
                    }
                }

                // Last Name
                VStack(alignment: .leading, spacing: 6) {
                    Text("Last Name *")
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundColor(.secondary)

                    HStack {
                        TextField("Enter last name", text: $lastName)
                            .textContentType(.familyName)
                            .textInputAutocapitalization(.words)
                            .autocorrectionDisabled()
                            .submitLabel(.done)
                            .focused($focusedField, equals: .lastName)
                            .onSubmit {
                                if canSubmit {
                                    Task {
                                        await saveAthlete()
                                    }
                                }
                            }

                        if !lastName.isEmpty {
                            ClearButton(
                                action: { lastName = "" },
                                accessibilityLabel: "Clear last name"
                            )
                        }
                    }
                    .padding(AppConfiguration.UI.mediumPadding)
                    .background(AppConfiguration.Colors.tertiaryBackground)
                    .cornerRadius(AppConfiguration.UI.mediumCornerRadius)

                    if let error = lastNameError {
                        Text(error)
                            .font(.caption)
                            .foregroundColor(AppConfiguration.Colors.error)
                    }
                }
            }
            .padding(.vertical, 4)
        } header: {
            Label("Athlete Information", systemImage: "person.fill")
        }
    }

    private var bulkAddSection: some View {
        SwiftUI.Section {
            VStack(spacing: 20) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(
                        "This will create multiple athletes with sequential names (e.g., Flyers 1, Flyers 2). You can assign skills later."
                    )
                    .font(.caption)
                    .foregroundColor(.secondary)
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("Number of Athletes")
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundColor(.secondary)

                    Stepper(value: $bulkCount, in: 1...50) {
                        Text("\(bulkCount)")
                            .fontWeight(.semibold)
                    }
                    .padding(AppConfiguration.UI.mediumPadding)
                    .background(AppConfiguration.Colors.tertiaryBackground)
                    .cornerRadius(AppConfiguration.UI.mediumCornerRadius)
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("Name Prefix")
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundColor(.secondary)

                    HStack {
                        TextField("Prefix", text: $bulkPrefix)
                            .focused($focusedField, equals: .bulkPrefix)

                        if !bulkPrefix.isEmpty {
                            ClearButton(
                                action: { bulkPrefix = "" },
                                accessibilityLabel: "Clear prefix"
                            )
                        }
                    }
                    .padding(AppConfiguration.UI.mediumPadding)
                    .background(AppConfiguration.Colors.tertiaryBackground)
                    .cornerRadius(AppConfiguration.UI.mediumCornerRadius)
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("Start Numbering At")
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundColor(.secondary)

                    TextField("Start Number", value: $bulkStartNumber, format: .number)
                        .keyboardType(.numberPad)
                        .padding(AppConfiguration.UI.mediumPadding)
                        .background(AppConfiguration.Colors.tertiaryBackground)
                        .cornerRadius(AppConfiguration.UI.mediumCornerRadius)
                }
            }
            .padding(.vertical, 4)
        } header: {
            Label("Bulk Add Configuration", systemImage: "person.3.fill")
        }
    }

    private var routineAssignmentSection: some View {
        SwiftUI.Section {
            DisclosureGroup(isExpanded: $isRoutineAssignmentExpanded) {
                VStack(spacing: 16) {
                    ForEach(skillsBySection, id: \.sectionName) { section in
                        VStack(alignment: .leading, spacing: 8) {
                            Text(section.sectionName)
                                .font(.caption)
                                .fontWeight(.semibold)
                                .foregroundColor(.secondary)

                            ForEach(section.skills, id: \.id) { skill in
                                AthleteSkillAssignmentRow(
                                    skill: skill,
                                    isSelected: selectedSkillAssignments[skill.id ?? UUID()] != nil,
                                    selectedRole: selectedSkillAssignments[skill.id ?? UUID()] ?? nil,
                                    onToggle: { toggleSkillAssignment(skill) },
                                    onRoleChange: { role in
                                        setRole(role, for: skill)
                                    }
                                )
                            }
                        }
                    }
                }
                .padding(.vertical, 8)
            } label: {
                HStack {
                    Text("Assign to Routine")
                        .fontWeight(.medium)

                    Spacer()

                    if !selectedSkillAssignments.isEmpty {
                        Text("\(selectedSkillAssignments.count) selected")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }
        } header: {
            Label("Routine Assignments", systemImage: "figure.cheerleading")
        } footer: {
            Text(
                "Assign this athlete to skills in the current routine. For stunts, select a position."
            )
        }
    }

    // MARK: - Helper Methods

    private func loadExistingData() {
        if let existing = existingAthlete {
            // Load from firstName/lastName if available, otherwise parse from name
            if let first = existing.firstName, !first.isEmpty {
                firstName = first
                lastName = existing.lastName ?? ""
            } else if let name = existing.name {
                // Parse legacy name format
                let parsed = AthleteNameFormatter.parseName(name)
                firstName = parsed.first
                lastName = parsed.last
            }

            // Load existing skill assignments
            loadExistingSkillAssignments(for: existing)
        }
    }

    private func loadExistingSkillAssignments(for athlete: Athlete) {
        // Load skills athlete is directly assigned to
        if let skills = athlete.skills?.allObjects as? [Skill] {
            for skill in skills {
                guard let skillId = skill.id else { continue }
                if isStuntSkill(skill) {
                    // Determine which role the athlete has in this skill's stunt group
                    if let role = getRoleInStuntGroup(for: athlete, skill: skill) {
                        selectedSkillAssignments[skillId] = role
                    } else {
                        selectedSkillAssignments[skillId] = .flyer  // Default if no stunt group
                    }
                } else {
                    selectedSkillAssignments[skillId] = nil
                }
            }
        }
    }

    private func getRoleInStuntGroup(for athlete: Athlete, skill: Skill) -> StuntRole? {
        guard let stuntGroups = skill.stuntGroups?.allObjects as? [StuntGroup] else { return nil }

        for group in stuntGroups {
            if group.flyer?.objectID == athlete.objectID { return .flyer }
            if group.mainBase?.objectID == athlete.objectID { return .mainBase }
            if group.sideBase?.objectID == athlete.objectID { return .sideBase }
            if group.frontSpot?.objectID == athlete.objectID { return .frontSpot }
            if group.spotter?.objectID == athlete.objectID { return .spotter }
        }
        return nil
    }

    private func toggleSkillAssignment(_ skill: Skill) {
        guard let skillId = skill.id else { return }

        if selectedSkillAssignments[skillId] != nil {
            selectedSkillAssignments.removeValue(forKey: skillId)
        } else {
            // Default to nil role for individual skills, or .flyer for stunt skills
            if isStuntSkill(skill) {
                selectedSkillAssignments[skillId] = .flyer
            } else {
                selectedSkillAssignments[skillId] = nil
            }
        }
    }

    private func setRole(_ role: StuntRole?, for skill: Skill) {
        guard let skillId = skill.id else { return }
        selectedSkillAssignments[skillId] = role
    }

    private func isStuntSkill(_ skill: Skill) -> Bool {
        guard let categoryName = skill.category?.value(forKey: "name") as? String else {
            return false
        }
        return categoryName.contains("Stunt") || categoryName.contains("Toss")
    }

    private func saveAthlete() async {
        let trimmedFirst = firstName.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedLast = lastName.trimmingCharacters(in: .whitespacesAndNewlines)
        let fullName = "\(trimmedFirst) \(trimmedLast)"

        if trimmedFirst.isEmpty || trimmedLast.isEmpty {
            errorMessage = "Please enter both first and last name"
            return
        }

        if !isNameValid(trimmedFirst) || !isNameValid(trimmedLast) {
            errorMessage = "Please enter a specific name instead of 'Athlete' or 'New Athlete'"
            return
        }

        // Check for duplicates
        let athletes = team.athletes?.allObjects as? [Athlete] ?? []
        let isDuplicate = athletes.contains { athlete in
            if let existing = existingAthlete, existing.objectID == athlete.objectID {
                return false
            }
            return athlete.displayName.caseInsensitiveCompare(fullName) == .orderedSame
        }

        if isDuplicate {
            errorMessage = "An athlete with this name already exists on the team."
            return
        }

        isLoading = true
        errorMessage = nil

        let athleteToSave: Athlete

        if let existing = existingAthlete {
            // Update existing athlete
            existing.firstName = trimmedFirst
            existing.lastName = trimmedLast
            existing.name = fullName
            athleteToSave = existing
        } else {
            // Create new athlete
            let athlete = Athlete(context: viewContext)
            athlete.id = UUID()
            athlete.firstName = trimmedFirst
            athlete.lastName = trimmedLast
            athlete.name = fullName
            athlete.team = team
            athleteToSave = athlete
        }

        // Handle routine assignments
        await updateAthleteSkillAssignments(athleteToSave)

        // Save context
        do {
            try viewContext.save()
            resetForm()
            onSave()
            dismiss()
        } catch {
            AppLogger.error("Error saving athlete: \(error.localizedDescription)", category: .ui)
            errorMessage = "Failed to save athlete. Please try again."
        }

        isLoading = false
    }

    private func saveBulkAthletes() async {
        isLoading = true
        errorMessage = nil

        let prefix = bulkPrefix.trimmingCharacters(in: .whitespacesAndNewlines)
        let start = bulkStartNumber
        let count = bulkCount

        if !isNameValid(prefix) {
            errorMessage = "Please enter a specific name prefix instead of 'Athlete' or 'New Athlete'"
            isLoading = false
            return
        }

        guard count > 0 else {
            errorMessage = "Number of athletes must be greater than zero"
            isLoading = false
            return
        }

        for i in 0..<count {
            let number = start + i
            let fullName = "\(prefix) \(number)"

            let athlete = Athlete(context: viewContext)
            athlete.id = UUID()
            athlete.firstName = prefix
            athlete.lastName = "\(number)"
            athlete.name = fullName
            athlete.team = team
        }

        do {
            try viewContext.save()
            resetForm()
            onSave()
            dismiss()
        } catch {
            AppLogger.error(
                "Error bulk saving athletes: \(error.localizedDescription)", category: .ui)
            errorMessage = "Failed to save athletes. Please try again."
        }

        isLoading = false
    }

    private func calculateNextAthleteNumber() {
        let athletes = team.athletes?.allObjects as? [Athlete] ?? []
        if athletes.isEmpty {
            bulkStartNumber = 1
            return
        }

        // Try to find the highest number in existing athletes with the current prefix
        let prefix = bulkPrefix.trimmingCharacters(in: .whitespacesAndNewlines)
        var maxNumber = 0

        for athlete in athletes {
            guard let name = athlete.name, name.hasPrefix(prefix) else { continue }
            // Extract the number part
            let suffix = name.dropFirst(prefix.count).trimmingCharacters(
                in: .whitespacesAndNewlines)
            if let number = Int(suffix) {
                maxNumber = max(maxNumber, number)
            }
        }

        bulkStartNumber = maxNumber + 1
    }

    private func updateAthleteSkillAssignments(_ athlete: Athlete) async {
        // Get current assignments
        let currentSkills = Set((athlete.skills?.allObjects as? [Skill] ?? []).compactMap { $0.id })
        let newSkillIds = Set(selectedSkillAssignments.keys)

        // Skills to remove
        let skillsToRemove = currentSkills.subtracting(newSkillIds)
        for skillId in skillsToRemove {
            guard let skill = routineSkills.first(where: { $0.id == skillId }) else { continue }
            skill.removeFromAthletes(athlete)

            // Also remove from any stunt groups for this skill
            if let stuntGroups = skill.stuntGroups?.allObjects as? [StuntGroup] {
                for group in stuntGroups {
                    removeAthleteFromStuntGroup(athlete: athlete, stuntGroup: group)
                }
            }
        }

        // Skills to add or update
        for (skillId, role) in selectedSkillAssignments {
            guard let skill = routineSkills.first(where: { $0.id == skillId }) else { continue }

            if isStuntSkill(skill), let role = role {
                await assignToStuntPosition(athlete: athlete, skill: skill, role: role)
            } else {
                // Assign directly to skill if not already assigned
                if !currentSkills.contains(skillId) {
                    skill.addToAthletes(athlete)
                }
            }
        }
    }

    private func removeAthleteFromStuntGroup(athlete: Athlete, stuntGroup: StuntGroup) {
        if stuntGroup.flyer?.objectID == athlete.objectID { stuntGroup.flyer = nil }
        if stuntGroup.mainBase?.objectID == athlete.objectID { stuntGroup.mainBase = nil }
        if stuntGroup.sideBase?.objectID == athlete.objectID { stuntGroup.sideBase = nil }
        if stuntGroup.frontSpot?.objectID == athlete.objectID { stuntGroup.frontSpot = nil }
        if stuntGroup.spotter?.objectID == athlete.objectID { stuntGroup.spotter = nil }
    }

    private func assignToStuntPosition(athlete: Athlete, skill: Skill, role: StuntRole) async {
        // First, assign athlete to the skill
        skill.addToAthletes(athlete)

        // Then handle stunt group assignment
        guard let stuntGroups = skill.stuntGroups?.allObjects as? [StuntGroup] else { return }

        if let existingGroup = stuntGroups.first {
            // Update existing stunt group - swap the athlete into the position
            setAthleteInRole(athlete: athlete, stuntGroup: existingGroup, role: role)
        } else {
            // Create new stunt group for this skill
            let stuntGroup = StuntGroup(context: viewContext)
            stuntGroup.id = UUID()
            stuntGroup.name = skill.name ?? "Stunt Group"
            stuntGroup.createdDate = Date()
            stuntGroup.team = team
            stuntGroup.addToSkills(skill)

            // Set the athlete in the specified position
            setAthleteInRole(athlete: athlete, stuntGroup: stuntGroup, role: role)
        }
    }

    private func setAthleteInRole(athlete: Athlete, stuntGroup: StuntGroup, role: StuntRole) {
        switch role {
        case .flyer:
            stuntGroup.flyer = athlete
        case .mainBase:
            stuntGroup.mainBase = athlete
        case .sideBase:
            stuntGroup.sideBase = athlete
        case .frontSpot:
            stuntGroup.frontSpot = athlete
        case .spotter:
            stuntGroup.spotter = athlete
        }
    }

    private func resetForm() {
        firstName = ""
        lastName = ""
        selectedSkillAssignments = [:]
        errorMessage = nil
        isLoading = false
    }
}

// MARK: - Skill Assignment Row

private struct AthleteSkillAssignmentRow: View {
    let skill: Skill
    let isSelected: Bool
    let selectedRole: StuntRole?
    let onToggle: () -> Void
    let onRoleChange: (StuntRole?) -> Void

    private var isStuntSkill: Bool {
        guard let categoryName = skill.category?.value(forKey: "name") as? String else {
            return false
        }
        return categoryName.contains("Stunt") || categoryName.contains("Toss")
    }

    private var currentAssignees: String {
        // Show who's already assigned
        if isStuntSkill {
            if let stuntGroups = skill.stuntGroups?.allObjects as? [StuntGroup],
                let group = stuntGroups.first {
                var positions: [String] = []
                if let flyer = group.flyer {
                    positions.append("F: \(AthleteNameFormatter.shortName(for: flyer))")
                }
                if let mainBase = group.mainBase {
                    positions.append("MB: \(AthleteNameFormatter.shortName(for: mainBase))")
                }
                if let sideBase = group.sideBase {
                    positions.append("SB: \(AthleteNameFormatter.shortName(for: sideBase))")
                }
                return positions.isEmpty ? "" : positions.joined(separator: ", ")
            }
        } else {
            if let athletes = skill.athletes?.allObjects as? [Athlete], !athletes.isEmpty {
                // ⚡ Bolt: Use .lazy.map to avoid intermediate array allocation
                let names = athletes.prefix(3).lazy.map { AthleteNameFormatter.shortName(for: $0) }
                let suffix = athletes.count > 3 ? " +\(athletes.count - 3)" : ""
                return names.joined(separator: ", ") + suffix
            }
        }
        return ""
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Button(action: onToggle) {
                HStack {
                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                        .foregroundColor(isSelected ? .accentColor : .secondary)
                        .font(.title3)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(skill.name ?? "Unknown Skill")
                            .font(.subheadline)
                            .fontWeight(.medium)
                            .foregroundColor(.primary)

                        if !currentAssignees.isEmpty {
                            Text(currentAssignees)
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }

                    Spacer()

                    if isStuntSkill {
                        Image(systemName: "person.3.fill")
                            .font(.caption)
                            .foregroundColor(.orange)
                    }
                }
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : [.isButton])

            // Position picker for stunt skills when selected
            if isSelected && isStuntSkill {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(StuntRole.allCases, id: \.self) { role in
                            RoleChip(
                                role: role,
                                skill: skill,
                                isSelected: selectedRole == role
                            ) { onRoleChange(role) }
                        }
                    }
                }
                .padding(.leading, 32)
            }
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Helper Components

private struct ClearButton: View {
    let action: () -> Void
    let accessibilityLabel: String

    var body: some View {
        Button(action: action) {
            Image(systemName: "multiply.circle.fill")
                .foregroundColor(.secondary)
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityLabel)
    }
}

// MARK: - Role Chip

private struct RoleChip: View {
    let role: StuntRole
    let skill: Skill
    let isSelected: Bool
    let onTap: () -> Void

    private var assignedAthlete: Athlete? {
        guard let stuntGroups = skill.stuntGroups?.allObjects as? [StuntGroup],
            let group = stuntGroups.first
        else { return nil }

        switch role {
        case .flyer: return group.flyer
        case .mainBase: return group.mainBase
        case .sideBase: return group.sideBase
        case .frontSpot: return group.frontSpot
        case .spotter: return group.spotter
        }
    }

    private var isOccupied: Bool {
        assignedAthlete != nil
    }

    private var occupantName: String? {
        assignedAthlete.flatMap { AthleteNameFormatter.initials(for: $0) }
    }

    private var accessibilityLabelString: String {
        let status: String
        if let name = assignedAthlete?.name {
            status = "occupied by \(name)"
        } else {
            status = "available"
        }
        return "\(role.rawValue), \(status)"
    }

    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 2) {
                Text(role.rawValue)
                    .font(.caption2)
                    .fontWeight(isSelected ? .bold : .regular)

                if let initials = occupantName {
                    Text("(\(initials))")
                        .font(.caption2)
                        .foregroundColor(.orange)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(
                RoundedRectangle(cornerRadius: AppConfiguration.UI.smallCornerRadius)
                    .fill(
                        isSelected
                            ? Color.accentColor
                            : (isOccupied
                                ? Color.orange.opacity(0.2)
                                : AppConfiguration.Colors.tertiaryBackground))
            )
            .foregroundColor(isSelected ? .white : .primary)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(verbatim: accessibilityLabelString))
        .accessibilityAddTraits(isSelected ? [.isSelected, .isButton] : [.isButton])
        .accessibilityHint("Double tap to assign this role.")
    }
}

// MARK: - Convenience Initializers

extension AddAthleteView {
    static func addAthlete(team: Team, onSave: @escaping () -> Void = {}) -> AddAthleteView {
        AddAthleteView(
            team: team,
            existingAthlete: nil as Athlete?,
            onSave: onSave
        ) {}
    }

    static func editAthlete(team: Team, athlete: Athlete, onSave: @escaping () -> Void = {})
        -> AddAthleteView {
        AddAthleteView(
            team: team,
            existingAthlete: athlete,
            onSave: onSave
        ) {}
    }
}

#Preview {
    let context = PersistenceController.shared.container.viewContext
    let team = Team(context: context)
    team.id = UUID()
    team.name = "Sample Team"
    team.createdDate = Date()
    return AddAthleteView.addAthlete(team: team)
}
