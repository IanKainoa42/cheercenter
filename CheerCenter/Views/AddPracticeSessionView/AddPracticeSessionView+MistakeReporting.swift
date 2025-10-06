import SwiftUI
import CoreData

struct AddPracticeSessionViewMistakeReporting: View {
    let allSkills: [Skill]
    @Binding var attendanceStatuses: [NSManagedObjectID: AttendanceStatus]
    let onAdd: (MistakeReport) -> Void

    // Local selection state for this subview
    @State private var selectedSkill: Skill?
    @State private var selectedMistakeType: PerformanceStatus?
    @State private var selectedAthlete: Athlete?
    @State private var selectedStuntGroup: StuntGroup?

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Report Mistakes")
                .font(.title2)
                .fontWeight(.semibold)
            
            Text("Select skills that had issues during this run-thru")
                .font(.subheadline)
                .foregroundColor(.secondary)
            
            VStack(spacing: 16) {
                MistakeTypeSelector(selectedMistakeType: $selectedMistakeType)
                    .onChange(of: selectedMistakeType) { _, _ in
                        resetSelections()
                    }

                if selectedMistakeType != nil {
                    SkillSelector(
                        allSkills: allSkills,
                        selectedMistakeType: $selectedMistakeType,
                        selectedSkill: $selectedSkill
                    )
                    .onChange(of: selectedSkill) { _, _ in
                        selectedAthlete = nil
                    }
                }

                if let skill = selectedSkill {
                    if isBuildingSkill(skill) {
                        StuntGroupSelector(
                            attendanceStatuses: $attendanceStatuses,
                            selectedSkill: $selectedSkill,
                            selectedStuntGroup: $selectedStuntGroup
                        )
                    } else {
                        AthleteSelector(
                            attendanceStatuses: $attendanceStatuses,
                            selectedSkill: $selectedSkill,
                            selectedAthlete: $selectedAthlete
                        )
                    }
                }

                if selectedSkill != nil && selectedMistakeType != nil {
                    Button(action: addMistake) {
                        HStack {
                            Image(systemName: "plus.circle.fill")
                            Text("Add Mistake")
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.blue)
                        .foregroundColor(.white)
                        .cornerRadius(12)
                    }
                }
            }
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(UIColor.secondarySystemBackground))
        )
    }

    private func resetSelections() {
        selectedSkill = nil
        selectedAthlete = nil
        selectedStuntGroup = nil
    }

    private func addMistake() {
        guard let skill = selectedSkill, let mistakeType = selectedMistakeType else { return }
        let report = MistakeReport(skill: skill, mistakeType: mistakeType, athlete: selectedAthlete, stuntGroup: selectedStuntGroup)
        onAdd(report)
        resetSelections()
        selectedMistakeType = nil
    }
}

private func isBuildingSkill(_ skill: Skill) -> Bool {
    let name = skill.name ?? ""
    let section = skill.sectionName ?? ""
    return OfficialSkillsData.shared.isStuntSkill(name) ||
           OfficialSkillsData.shared.isTossSkill(name) ||
           section.lowercased().contains("pyramid")
}

#Preview("Mistake Reporting") {
    let context = PersistenceController.preview.container.viewContext
    let skill = Skill(context: context)
    skill.name = "Standing Tuck"
    let routine = Routine(context: context)
    routine.addToSkills(skill)
    @State var statuses: [NSManagedObjectID: AttendanceStatus] = [:]
    return AddPracticeSessionViewMistakeReporting(
        allSkills: [skill],
        attendanceStatuses: $statuses,
        onAdd: { _ in }
    )
    .environment(\.managedObjectContext, context)
    .padding()
}
