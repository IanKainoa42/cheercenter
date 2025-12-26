import SwiftUI

struct AddRoutineView: View {
    let team: Team
    @EnvironmentObject var routineViewModel: RoutineViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var selectedSections: Set<String> = ["Opening"]
    @State private var customSectionName = ""
    @State private var showingCustomSection = false

    private let commonSections = [
        "Opening", "Standing Tumbling 1", "Standing Tumbling 2",
        "Running Tumbling 1", "Running Tumbling 2", "Tosses",
        "Jumps", "Stunts", "Max Stunt", "Pyramid 1", "Pyramid 2", "Dance",
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    // Section Selection
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Select Initial Sections")
                            .font(.headline)

                        Text(
                            "Choose which sections to include in your routine. You can add more later."
                        )
                        .font(.caption)
                        .foregroundColor(.secondary)

                        LazyVGrid(
                            columns: [
                                GridItem(.flexible()),
                                GridItem(.flexible()),
                            ], spacing: 8
                        ) {
                            ForEach(commonSections, id: \.self) { section in
                                SectionToggleView(
                                    sectionName: section,
                                    isSelected: selectedSections.contains(section)
                                ) {
                                    if selectedSections.contains(section) {
                                        selectedSections.remove(section)
                                    } else {
                                        selectedSections.insert(section)
                                    }
                                }
                            }
                        }

                        Button("Add Custom Section") {
                            showingCustomSection = true
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    }
                    .padding(.horizontal)

                    // Preview
                    if !selectedSections.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Routine Preview")
                                .font(.headline)

                            VStack(alignment: .leading, spacing: 8) {
                                Text("Your routine will include:")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)

                                ForEach(Array(selectedSections).sorted(), id: \.self) { section in
                                    HStack {
                                        Image(systemName: "checkmark.circle.fill")
                                            .foregroundColor(.green)
                                            .font(.caption)
                                        Text(section)
                                            .font(.caption)
                                        Spacer()
                                    }
                                }
                            }
                            .padding()
                            .background(Color(UIColor.systemGray6))
                            .cornerRadius(8)
                        }
                        .padding(.horizontal)
                    }

                    Spacer(minLength: 20)
                }
                .padding(.vertical)
            }
            .navigationTitle("New Routine")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Create") {
                        Task {
                            await routineViewModel.addRoutine(
                                to: team, initialSections: selectedSections)
                            dismiss()
                        }
                    }
                    .disabled(selectedSections.isEmpty)
                }
            }
        }
        .sheet(isPresented: $showingCustomSection) {
            CustomSectionSheet(
                customSectionName: $customSectionName,
                selectedSections: $selectedSections
            )
        }
    }
}

struct SectionToggleView: View {
    let sectionName: String
    let isSelected: Bool
    let onToggle: () -> Void

    @ViewBuilder
    var body: some View {
        if isSelected {
            Button(action: onToggle) {
                HStack {
                    Text(sectionName)
                        .font(.caption)
                        .lineLimit(1)

                    Spacer()

                    Image(systemName: "checkmark")
                        .font(.caption)
                        .foregroundColor(.white)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
            }
            .buttonStyle(.borderedProminent)
            .tint(.blue)
        } else {
            Button(action: onToggle) {
                HStack {
                    Text(sectionName)
                        .font(.caption)
                        .lineLimit(1)

                    Spacer()
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
            }
            .buttonStyle(.bordered)
            .tint(.secondary)
        }
    }
}

struct CustomSectionSheet: View {
    @Binding var customSectionName: String
    @Binding var selectedSections: Set<String>
    @Environment(\.dismiss) private var dismiss
    @FocusState private var isTextFieldFocused: Bool

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Custom Section Name")
                        .font(.headline)

                    TextField("Enter section name", text: $customSectionName)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                        .submitLabel(.done)
                        .focused($isTextFieldFocused)
                        .onSubmit {
                            addCustomSection()
                        }
                }
                .padding()

                Spacer()
            }
            .navigationTitle("Add Custom Section")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Add") {
                        addCustomSection()
                    }
                    .disabled(
                        customSectionName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
        .task {
            // Delay focus to allow view transition to complete and avoid keyboard hanging
            try? await Task.sleep(nanoseconds: 500_000_000) // 0.5 seconds
            isTextFieldFocused = true
        }
        .onTapGesture {
            isTextFieldFocused = false
        }
    }

    private func addCustomSection() {
        let trimmedName = customSectionName.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedName.isEmpty {
            selectedSections.insert(trimmedName)
            customSectionName = ""
            dismiss()
        }
    }
}

#Preview {
    @MainActor
    func makePreview() -> some View {
        let context = PersistenceController.shared.container.viewContext
        let team = Team(context: context)
        team.id = UUID()
        team.name = "Sample Team"
        team.createdDate = Date()
        return AddRoutineView(team: team)
            .environmentObject(
                RoutineViewModel(
                    categoryService: SkillCategoryService.shared,
                    routineCRUDService: RoutineCRUDService(context: context)))
    }
    return makePreview()
}
