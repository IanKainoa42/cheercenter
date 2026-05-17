import CoreData
import SwiftUI

/// Sheet for selecting a target section when moving skills
struct MoveSectionSheet: View {
    let currentRoutine: Routine?
    // ⚡ Bolt: Excluded sections stored as a Set for O(1) containment checks downstream.
    let excludedSections: Set<Int16>
    let onSectionChosen: (Int16) -> Void
    let onCancel: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var selectedSection: Int16?
    @State private var sections: [Int16] = []

    var body: some View {
        NavigationStack {
            VStack {
                VStack(spacing: 16) {
                    Text("Choose target section")
                        .font(.headline)
                        .padding(.top)

                    if !sections.isEmpty {
                        Picker("Section", selection: $selectedSection) {
                            ForEach(sections, id: \.self) { sectionNumber in
                                Text("Section \(sectionNumber)").tag(Int16?(sectionNumber))
                            }
                        }
                        .pickerStyle(.wheel)
                        .padding()
                    } else {
                        Text("No sections available")
                            .foregroundColor(.secondary)
                            .padding()
                    }
                }

                Spacer()
            }
            .navigationTitle("Move to Section")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Move") {
                        guard let section = selectedSection else { return }
                        onSectionChosen(section)
                        dismiss()
                    }
                    .fontWeight(.bold)
                    .disabled(selectedSection == nil)
                }
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        onCancel()
                        dismiss()
                    }
                }
            }
        }
        .presentationDetents([.medium, .large])
        .interactiveDismissDisabled()
        .onAppear {
            if let routine = currentRoutine {
                // Get sections from Section entities (preferred) or derive from skills
                let sections = (routine.sections?.allObjects as? [Section] ?? [])
                    .sorted { $0.order < $1.order }
                    .map { $0.order }
                
                let sectionOrders: [Int16]
                if !sections.isEmpty {
                    sectionOrders = sections
                } else {
                    // Fallback: derive from skills
                    let allSkills = routine.skills?.allObjects as? [Skill] ?? []
                    sectionOrders = Set(allSkills.lazy.map { $0.sectionOrder }).sorted()
                }
                
                self.sections = sectionOrders.filter { !excludedSections.contains($0) }
                self.selectedSection = self.sections.first
            }
        }
    }
}
