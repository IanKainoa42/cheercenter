import CoreData
import SwiftUI

// MARK: - Simple Mistakes Section

struct AddPracticeSessionViewSimpleMistakes: View {
    let allSkills: [Skill]
    let attendanceStatuses: [Athlete: AttendanceStatus]
    @Binding var reportedMistakes: [PartialMistakeReport]
    let onAdd: (PartialMistakeReport) -> Void
    let onUpdate: (PartialMistakeReport) -> Void
    let onRemove: (PartialMistakeReport) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header
            HStack {
                Text("What mistakes were there?")
                    .font(.headline)
                    .fontWeight(.semibold)

                Spacer()

                if !reportedMistakes.isEmpty {
                    let totalDeduction =
                        reportedMistakes
                        .compactMap { $0.mistakeType?.recommendedDeduction }
                        .reduce(0.0, +)
                    Text("\(totalDeduction, specifier: "%.2f") pts")
                        .font(.subheadline)
                        .foregroundColor(.red)
                        .fontWeight(.semibold)
                }
            }

            // Simple Mistake Type Selector
            SimpleMistakeTypeSelector { mistakeType in
                let partial = PartialMistakeReport(mistakeType: mistakeType)
                onAdd(partial)
            }

            // List of Reported Mistakes
            if reportedMistakes.isEmpty {
                Text("No mistakes reported")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .italic()
                    .padding(.vertical, 8)
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(reportedMistakes) { mistake in
                        SimpleMistakeRow(
                            mistake: mistake,
                            allSkills: allSkills,
                            attendanceStatuses: attendanceStatuses,
                            onUpdate: { updated in
                                onUpdate(updated)
                            },
                            onRemove: {
                                onRemove(mistake)
                            }
                        )
                    }
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
    }
}

// MARK: - Simple Mistake Type Selector

struct SimpleMistakeTypeSelector: View {
    let onMistakeAdded: (PerformanceStatus) -> Void

    private var mistakeTypes: [PerformanceStatus] {
        [
            .buildingFall,
            .athleteFall,
            .majorBuildingFall,
            .majorAthleteFall,
            .buildingBobble,
            .missedSkill,
        ]
    }

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(mistakeTypes, id: \.self) { mistakeType in
                    Button(action: {
                        onMistakeAdded(mistakeType)
                    }) {
                        VStack(spacing: 4) {
                            Text(mistakeType.rawValue)
                                .font(.caption)
                                .fontWeight(.medium)
                            Text("\(mistakeType.recommendedDeduction, specifier: "%.2f")")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Color.red.opacity(0.1))
                        .foregroundColor(.red)
                        .cornerRadius(8)
                    }
                }
            }
            .padding(.vertical, 4)
        }
    }
}

// MARK: - Simple Mistake Row

struct SimpleMistakeRow: View {
    let mistake: PartialMistakeReport
    let allSkills: [Skill]
    let attendanceStatuses: [Athlete: AttendanceStatus]
    let onUpdate: (PartialMistakeReport) -> Void
    let onRemove: () -> Void

    @State private var isExpanded = false

    private var isComplete: Bool {
        mistake.isComplete
    }

    var body: some View {
        VStack(spacing: 0) {
            // Minimal Display
            Button(action: {
                withAnimation {
                    isExpanded.toggle()
                }
            }) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 6) {
                            if let mistakeType = mistake.mistakeType {
                                Text(mistakeType.rawValue)
                                    .font(.subheadline)
                                    .fontWeight(.semibold)
                                    .foregroundColor(.red)
                            } else {
                                Text("Mistake")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                            }

                            if !isComplete {
                                Text("•")
                                    .foregroundColor(.orange)
                                Text("Add Details")
                                    .font(.caption2)
                                    .foregroundColor(.orange)
                                    .fontWeight(.medium)
                            }
                        }

                        if isComplete {
                            // Show details without repeating mistake type (already shown as title)
                            if let skill = mistake.skill {
                                Text(skill.name ?? "Unknown Skill")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            } else if let group = mistake.stuntGroup {
                                Text(group.name ?? "Stunt Group")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            } else if let athlete = mistake.athlete {
                                Text(AthleteNameFormatter.fullName(for: athlete))
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            } else {
                                Text("Generic")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        } else {
                            Text("Tap to add details")
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .italic()
                        }
                    }

                    Spacer()

                    VStack(alignment: .trailing, spacing: 4) {
                        if let completeMistake = mistake.toMistakeReport() {
                            Text("\(completeMistake.deduction, specifier: "%.2f") pts")
                                .font(.subheadline)
                                .fontWeight(.semibold)
                                .foregroundColor(.red)
                        } else if let type = mistake.mistakeType {
                            Text(
                                "\(type.recommendedDeduction, specifier: "%.2f") pts"
                            )
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        }

                        Button(action: onRemove) {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundColor(.red)
                                .font(.title3)
                        }
                    }
                }
                .padding(12)
                .background(
                    RoundedRectangle(cornerRadius: 8)
                        .fill(isComplete ? Color(.systemGray6) : Color.orange.opacity(0.1))
                )
            }

            // Expanded Detail Form
            if isExpanded {
                MistakeDetailExpander(
                    mistake: mistake,
                    allSkills: allSkills,
                    attendanceStatuses: attendanceStatuses,
                    onSave: { updated in
                        onUpdate(updated)
                        withAnimation {
                            isExpanded = false
                        }
                    },
                    onCancel: {
                        withAnimation {
                            isExpanded = false
                        }
                    }
                )
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
    }
}

// MARK: - Mistake Detail Expander

struct MistakeDetailExpander: View {
    let mistake: PartialMistakeReport
    let allSkills: [Skill]
    let attendanceStatuses: [Athlete: AttendanceStatus]
    let onSave: (PartialMistakeReport) -> Void
    let onCancel: () -> Void

    @State private var selectedPath: DetailPath?
    @State private var selectedSkill: Skill?
    @State private var selectedAthlete: Athlete?
    @State private var selectedStuntGroup: StuntGroup?

    enum DetailPath {
        case skill
        case athlete
        case stuntGroup
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Path Selection (if not already chosen)
            if selectedPath == nil {
                Text("Add details by selecting:")
                    .font(.subheadline)
                    .fontWeight(.medium)

                HStack(spacing: 8) {
                    Button(action: { selectedPath = .skill }) {
                        Text("Skill")
                            .font(.subheadline)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .background(Color.blue)
                            .foregroundColor(.white)
                            .cornerRadius(8)
                    }

                    Button(action: { selectedPath = .athlete }) {
                        Text("Athlete")
                            .font(.subheadline)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .background(Color.blue)
                            .foregroundColor(.white)
                            .cornerRadius(8)
                    }

                    if mistake.mistakeType?.applicableSkillTypes.contains(.stunting) == true {
                        Button(action: { selectedPath = .stuntGroup }) {
                            Text("Stunt Group")
                                .font(.subheadline)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 8)
                                .background(Color.blue)
                                .foregroundColor(.white)
                                .cornerRadius(8)
                        }
                    }
                }
            }

            // Skill Path
            if selectedPath == .skill {
                SkillPathSelector(
                    allSkills: allSkills,
                    mistakeType: mistake.mistakeType,
                    selectedSkill: $selectedSkill,
                    selectedAthlete: $selectedAthlete,
                    selectedStuntGroup: $selectedStuntGroup,
                    attendanceStatuses: attendanceStatuses
                )
            }

            // Athlete Path
            if selectedPath == .athlete {
                AthletePathSelector(
                    allSkills: allSkills,
                    attendanceStatuses: attendanceStatuses,
                    selectedAthlete: $selectedAthlete,
                    selectedSkill: $selectedSkill
                )
            }

            // Stunt Group Path
            if selectedPath == .stuntGroup {
                StuntGroupPathSelector(
                    allSkills: allSkills,
                    selectedStuntGroup: $selectedStuntGroup,
                    selectedSkill: $selectedSkill,
                    attendanceStatuses: attendanceStatuses
                )
            }

            // Action Buttons
            HStack {
                Button("Cancel", action: onCancel)
                    .buttonStyle(.bordered)

                Spacer()

                Button("Save") {
                    var updated = mistake
                    updated.skill = selectedSkill
                    updated.athlete = selectedAthlete
                    updated.stuntGroup = selectedStuntGroup
                    onSave(updated)
                }
                .buttonStyle(.borderedProminent)
                .disabled(
                    selectedSkill == nil && selectedAthlete == nil && selectedStuntGroup == nil)
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(8)
        .onAppear {
            // Initialize from existing mistake
            selectedSkill = mistake.skill
            selectedAthlete = mistake.athlete
            selectedStuntGroup = mistake.stuntGroup

            // Auto-select path if we have existing data
            if mistake.skill != nil {
                selectedPath = .skill
            } else if mistake.athlete != nil {
                selectedPath = .athlete
            } else if mistake.stuntGroup != nil {
                selectedPath = .stuntGroup
            }
        }
    }
}

// MARK: - Skill Path Selector

struct SkillPathSelector: View {
    let allSkills: [Skill]
    let mistakeType: PerformanceStatus?
    @Binding var selectedSkill: Skill?
    @Binding var selectedAthlete: Athlete?
    @Binding var selectedStuntGroup: StuntGroup?
    let attendanceStatuses: [Athlete: AttendanceStatus]

    @State private var filteredSkills: [Skill] = []
    @State private var availableAthletes: [Athlete] = []
    @State private var availableStuntGroups: [StuntGroup] = []

    private func updateFilteredSkills() {
        guard let mistakeType = mistakeType else {
            filteredSkills = allSkills
            return
        }
        let applicableTypes = mistakeType.applicableSkillTypes
        filteredSkills = allSkills.filter { skill in
            let skillType = SkillType.type(for: skill)
            return applicableTypes.contains(skillType)
        }
    }

    private func updateAvailableAthletes() {
        guard let skill = selectedSkill,
            let athletesSet = skill.athletes as? Set<Athlete>
        else {
            availableAthletes = []
            return
        }
        availableAthletes = Array(athletesSet)
            .filter { attendanceStatuses[$0] == .present }
            .sorted { (AthleteNameFormatter.fullName(for: $0)) < (AthleteNameFormatter.fullName(for: $1)) }
    }

    private func updateAvailableStuntGroups() {
        guard let skill = selectedSkill,
            let groupsSet = skill.stuntGroups as? Set<StuntGroup>
        else {
            availableStuntGroups = []
            return
        }
        availableStuntGroups = Array(groupsSet)
            .sorted { ($0.name ?? "") < ($1.name ?? "") }
    }

    private var skillType: SkillType? {
        guard let skill = selectedSkill else { return nil }
        return SkillType.type(for: skill)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Select Skill:")
                .font(.subheadline)
                .fontWeight(.medium)

            Picker("Skill", selection: $selectedSkill) {
                Label("Choose skill...", systemImage: "figure.run").tag(nil as Skill?)
                ForEach(filteredSkills, id: \.objectID) { skill in
                    Text(skill.name ?? "Unknown").tag(skill as Skill?)
                }
            }
            .pickerStyle(.menu)
            .onChange(of: selectedSkill) { _, _ in
                // Clear athlete/group when skill changes
                selectedAthlete = nil
                selectedStuntGroup = nil
                updateAvailableAthletes()
                updateAvailableStuntGroups()
            }

            if let skillType = skillType {
                if skillType == .tumbling || skillType == .jumping || skillType == .dancing {
                    Text("Select Athlete:")
                        .font(.subheadline)
                        .fontWeight(.medium)

                    Picker("Athlete", selection: $selectedAthlete) {
                        Label("Choose athlete...", systemImage: "person.badge.plus").tag(nil as Athlete?)
                        ForEach(availableAthletes, id: \.objectID) { athlete in
                            Text(AthleteNameFormatter.fullName(for: athlete)).tag(athlete as Athlete?)
                        }
                    }
                    .pickerStyle(.menu)
                } else if skillType == .stunting {
                    Text("Select Stunt Group:")
                        .font(.subheadline)
                        .fontWeight(.medium)

                    Picker("Stunt Group", selection: $selectedStuntGroup) {
                        Label("Choose group...", systemImage: "person.3").tag(nil as StuntGroup?)
                        ForEach(availableStuntGroups, id: \.objectID) { group in
                            Text(group.name ?? "Unknown").tag(group as StuntGroup?)
                        }
                    }
                    .pickerStyle(.menu)
                }
            }
        }
        .onAppear {
            updateFilteredSkills()
            updateAvailableAthletes()
            updateAvailableStuntGroups()
        }
        .onChange(of: mistakeType) { _, _ in
            updateFilteredSkills()
        }
        .onChange(of: allSkills) { _, _ in
            updateFilteredSkills()
            updateAvailableAthletes()
            updateAvailableStuntGroups()
        }
        .onChange(of: attendanceStatuses) { _, _ in
            updateAvailableAthletes()
        }
    }
}

// MARK: - Athlete Path Selector

struct AthletePathSelector: View {
    let allSkills: [Skill]
    let attendanceStatuses: [Athlete: AttendanceStatus]
    @Binding var selectedAthlete: Athlete?
    @Binding var selectedSkill: Skill?

    @State private var availableAthletes: [Athlete] = []
    @State private var availableSkills: [Skill] = []

    private func updateAvailableAthletes() {
        // Get all athletes from all skills who are present
        let athletesSet = Set(
            allSkills.compactMap { skill in
                skill.athletes as? Set<Athlete>
            }.flatMap { $0 })

        availableAthletes = Array(athletesSet)
            .filter { attendanceStatuses[$0] == .present }
            .sorted { (AthleteNameFormatter.fullName(for: $0)) < (AthleteNameFormatter.fullName(for: $1)) }
    }

    private func updateAvailableSkills() {
        guard let athlete = selectedAthlete else {
            availableSkills = []
            return
        }
        availableSkills = allSkills.filter { skill in
            guard let athletesSet = skill.athletes as? Set<Athlete> else { return false }
            return athletesSet.contains(athlete)
        }
        .sorted { ($0.name ?? "") < ($1.name ?? "") }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Select Athlete:")
                .font(.subheadline)
                .fontWeight(.medium)

            Picker("Athlete", selection: $selectedAthlete) {
                Label("Choose athlete...", systemImage: "person.badge.plus").tag(nil as Athlete?)
                ForEach(availableAthletes, id: \.objectID) { athlete in
                    Text(AthleteNameFormatter.fullName(for: athlete)).tag(athlete as Athlete?)
                }
            }
            .pickerStyle(.menu)
            .onChange(of: selectedAthlete) { _, _ in
                selectedSkill = nil
                updateAvailableSkills()
            }

            if selectedAthlete != nil {
                Text("Select Skill:")
                    .font(.subheadline)
                    .fontWeight(.medium)

                Picker("Skill", selection: $selectedSkill) {
                    Label("Choose skill...", systemImage: "figure.run").tag(nil as Skill?)
                    ForEach(availableSkills, id: \.objectID) { skill in
                        Text(skill.name ?? "Unknown").tag(skill as Skill?)
                    }
                }
                .pickerStyle(.menu)
            }
        }
        .onAppear {
            updateAvailableAthletes()
            updateAvailableSkills()
        }
        .onChange(of: allSkills) { _, _ in
            updateAvailableAthletes()
            updateAvailableSkills()
        }
        .onChange(of: attendanceStatuses) { _, _ in
            updateAvailableAthletes()
        }
    }
}

// MARK: - StuntGroupPathSelector

struct StuntGroupPathSelector: View {
    let allSkills: [Skill]
    @Binding var selectedStuntGroup: StuntGroup?
    @Binding var selectedSkill: Skill?
    let attendanceStatuses: [Athlete: AttendanceStatus]

    @State private var availableStuntGroups: [StuntGroup] = []
    @State private var availableSkills: [Skill] = []

    private func updateAvailableStuntGroups() {
        // Get all stunt groups from stunting skills
        let groupsSet = Set(
            allSkills
                .filter { SkillType.type(for: $0) == .stunting }
                .compactMap { $0.stuntGroups as? Set<StuntGroup> }
                .flatMap { $0 })

        availableStuntGroups = Array(groupsSet)
            .filter { group in
                // Only show groups where all members are present
                let members = getStuntGroupMembers(group)
                return members.allSatisfy { athlete in
                    attendanceStatuses[athlete] == .present
                }
            }
            .sorted { ($0.name ?? "") < ($1.name ?? "") }
    }

    private func updateAvailableSkills() {
        guard let group = selectedStuntGroup else {
            availableSkills = []
            return
        }
        availableSkills = allSkills.filter { skill in
            guard let groupsSet = skill.stuntGroups as? Set<StuntGroup> else { return false }
            return groupsSet.contains(group)
        }
        .sorted { ($0.name ?? "") < ($1.name ?? "") }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Select Stunt Group:")
                .font(.subheadline)
                .fontWeight(.medium)

            Picker("Stunt Group", selection: $selectedStuntGroup) {
                Label("Choose group...", systemImage: "person.3").tag(nil as StuntGroup?)
                ForEach(availableStuntGroups, id: \.objectID) { group in
                    Text(group.name ?? "Unknown").tag(group as StuntGroup?)
                }
            }
            .pickerStyle(.menu)
            .onChange(of: selectedStuntGroup) { _, _ in
                selectedSkill = nil
                updateAvailableSkills()
            }

            if selectedStuntGroup != nil {
                Text("Select Skill (optional):")
                    .font(.subheadline)
                    .fontWeight(.medium)

                Picker("Skill", selection: $selectedSkill) {
                    Label("None (Generic Mistake)", systemImage: "xmark.circle").tag(nil as Skill?)
                    ForEach(availableSkills, id: \.objectID) { skill in
                        Text(skill.name ?? "Unknown").tag(skill as Skill?)
                    }
                }
                .pickerStyle(.menu)
            }
        }
        .onAppear {
            updateAvailableStuntGroups()
            updateAvailableSkills()
        }
        .onChange(of: allSkills) { _, _ in
            updateAvailableStuntGroups()
            updateAvailableSkills()
        }
        .onChange(of: attendanceStatuses) { _, _ in
            updateAvailableStuntGroups()
        }
    }
}
