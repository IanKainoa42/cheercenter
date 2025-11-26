import CoreData
import SwiftUI

struct RoutineProgressionView: View {
    let team: Team
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var routineViewModel: RoutineViewModel
    @EnvironmentObject var skillViewModel: SkillViewModel

    @State private var currentStep: ProgressionStep = .intro
    @State private var selectedSections: [String] = [
        "Opening", "Standing Tumbling", "Running Tumbling", "Stunts", "Pyramid", "Jumps", "Dance",
    ]
    @State private var skillsBySection: [String: [String]] = [:]
    @State private var currentSectionIndex: Int = 0

    enum ProgressionStep {
        case intro
        case structure
        case content
        case review
    }

    var body: some View {
        NavigationStack {
            VStack {
                // Progress Indicator
                ProgressView(value: progressValue)
                    .padding()

                switch currentStep {
                case .intro:
                    introStep
                case .structure:
                    structureStep
                case .content:
                    contentStep
                case .review:
                    reviewStep
                }
            }
            .navigationTitle(stepTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    if currentStep != .intro {
                        Button("Back") {
                            goBack()
                        }
                    } else {
                        Button("Cancel") {
                            dismiss()
                        }
                    }
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    if currentStep == .review {
                        Button("Create Routine") {
                            createRoutine()
                        }
                    } else {
                        Button("Next") {
                            goNext()
                        }
                        .disabled(shouldDisableNext)
                    }
                }
            }
        }
    }

    private var progressValue: Double {
        switch currentStep {
        case .intro: return 0.1
        case .structure: return 0.3
        case .content:
            let total = Double(selectedSections.count)
            let current = Double(currentSectionIndex)
            return 0.3 + (0.5 * (current / max(total, 1)))
        case .review: return 0.9
        }
    }

    private var stepTitle: String {
        switch currentStep {
        case .intro: return "New Routine"
        case .structure: return "Routine Structure"
        case .content: return selectedSections[safe: currentSectionIndex] ?? "Add Skills"
        case .review: return "Review Routine"
        }
    }

    private var shouldDisableNext: Bool {
        switch currentStep {
        case .intro: return false
        case .structure: return selectedSections.isEmpty
        case .content: return false
        case .review: return false
        }
    }

    // MARK: - Steps

    private var introStep: some View {
        VStack(spacing: 24) {
            Image(systemName: "figure.dance")
                .font(.system(size: 64))
                .foregroundColor(.blue)
                .padding(.top, 40)

            Text("Let's build your routine!")
                .font(.title2.bold())

            Text("We'll guide you through setting up the sections and adding skills for your team.")
                .multilineTextAlignment(.center)
                .foregroundColor(.secondary)
                .padding(.horizontal)

            Spacer()
        }
    }

    private var structureStep: some View {
        List {
            SwiftUI.Section(header: Text("Sections Order")) {
                ForEach(selectedSections, id: \.self) { section in
                    Text(section)
                }
                .onMove { indices, newOffset in
                    selectedSections.move(fromOffsets: indices, toOffset: newOffset)
                }
                .onDelete { indices in
                    selectedSections.remove(atOffsets: indices)
                }
            }

            SwiftUI.Section(header: Text("Add Section")) {
                Button("Add Custom Section") {
                    // Simple prompt for now
                    selectedSections.append("New Section \(selectedSections.count + 1)")
                }
            }
        }
        .environment(\.editMode, .constant(.active))
    }

    private var contentStep: some View {
        VStack {
            if let sectionName = selectedSections[safe: currentSectionIndex] {
                Text("Add skills for \(sectionName)")
                    .font(.headline)
                    .padding()

                List {
                    ForEach(skillsBySection[sectionName] ?? [], id: \.self) { skillName in
                        Text(skillName)
                    }
                    .onDelete { indices in
                        var skills = skillsBySection[sectionName] ?? []
                        skills.remove(atOffsets: indices)
                        skillsBySection[sectionName] = skills
                    }

                    Button(action: {
                        // Placeholder for adding skill
                        var skills = skillsBySection[sectionName] ?? []
                        skills.append("New Skill \(skills.count + 1)")
                        skillsBySection[sectionName] = skills
                    }) {
                        Label("Add Skill", systemImage: "plus")
                    }
                }
            }
        }
    }

    private var reviewStep: some View {
        List {
            SwiftUI.Section(header: Text("Routine Details")) {
                HStack {
                    Text("Team")
                    Spacer()
                    Text(team.name ?? "Unknown")
                        .foregroundColor(.secondary)
                }
            }

            ForEach(selectedSections, id: \.self) { section in
                SwiftUI.Section(header: Text(section)) {
                    let skills = skillsBySection[section] ?? []
                    if skills.isEmpty {
                        Text("No skills added")
                            .italic()
                            .foregroundColor(.secondary)
                    } else {
                        ForEach(skills, id: \.self) { skill in
                            Text(skill)
                        }
                    }
                }
            }
        }
    }

    // MARK: - Navigation

    private func goNext() {
        switch currentStep {
        case .intro:
            currentStep = .structure
        case .structure:
            currentSectionIndex = 0
            currentStep = .content
        case .content:
            if currentSectionIndex < selectedSections.count - 1 {
                currentSectionIndex += 1
            } else {
                currentStep = .review
            }
        case .review:
            break
        }
    }

    private func goBack() {
        switch currentStep {
        case .intro:
            break
        case .structure:
            currentStep = .intro
        case .content:
            if currentSectionIndex > 0 {
                currentSectionIndex -= 1
            } else {
                currentStep = .structure
            }
        case .review:
            currentSectionIndex = selectedSections.count - 1
            currentStep = .content
        }
    }

    // MARK: - Creation

    private func createRoutine() {
        Task {
            // 1. Create Routine
            // We need to access the context. Since we are in a View, we can use the environment context or the view model's context.
            // Ideally, we should add a method to RoutineViewModel to handle this complex creation.
            // For now, I'll use the view model's addRoutine method and then add skills.

            // But wait, addRoutine is async and might not return the created routine easily if it just reloads.
            // I should probably implement a dedicated method in RoutineViewModel or use the context directly here for the specific logic.

            // Let's assume we can use the context directly for now to ensure we get the object back.
            let context = PersistenceController.shared.container.viewContext

            await context.perform {
                let routine = Routine(context: context)
                routine.id = UUID()
                routine.createdDate = Date()
                routine.team = team

                // Create Sections and Skills
                for (index, sectionName) in selectedSections.enumerated() {
                    let sectionOrder = Int16(index + 1)

                    // Create Section entity (for legacy/completeness)
                    // Use full CoreData entity name to avoid ambiguity if needed, but here context.perform should handle it.
                    // However, we have `Section` imported from CoreData and `SwiftUI.Section`.
                    // Since we are inside a file that imports SwiftUI, `Section` refers to SwiftUI.Section by default or is ambiguous.
                    // We need to be explicit about the Core Data entity.
                    // Assuming the Core Data class is named `Section` (as seen in RoutineCRUDService), we might need to alias it or use the module name if possible.
                    // But `Section` is a common name. Let's check if there is a type alias or if we can use `CheerCenter.Section`.
                    // Actually, looking at imports, we have `import CoreData`.
                    // If the entity class is `Section`, it conflicts with `SwiftUI.Section`.
                    // We should use the module name for the entity. Assuming the module is `CheerCenter`.
                    let section = CheerCenter.Section(context: context)
                    section.id = UUID()
                    section.name = sectionName
                    section.routine = routine

                    // Create Skills
                    if let skills = skillsBySection[sectionName] {
                        for skillName in skills {
                            let skill = Skill(context: context)
                            skill.id = UUID()
                            skill.name = skillName
                            skill.sectionName = sectionName
                            skill.sectionOrder = sectionOrder
                            skill.routine = routine
                            // Default difficulty?
                            skill.difficulty = "Unrated"
                        }
                    }
                }

                try? context.save()
            }

            dismiss()
        }
    }
}

extension Collection {
    subscript(safe index: Index) -> Element? {
        return indices.contains(index) ? self[index] : nil
    }
}
