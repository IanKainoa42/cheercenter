import CoreData
import SwiftUI

struct AddPracticeSessionViewMistakeReporting: View {
    let allSkills: [NSManagedObject]
    @Binding var attendanceStatuses: [NSManagedObjectID: AttendanceStatus]
    let onAdd: (MistakeReport) -> Void
    
    @State private var selectedMistakeType: PerformanceStatus?
    @State private var selectedSkill: NSManagedObject?
    @State private var selectedAthlete: NSManagedObject?
    @State private var selectedStuntGroup: NSManagedObject?
    
    private var availableAthletes: [NSManagedObject] {
        allSkills.compactMap { skill in
            skill.value(forKey: "athletes") as? NSSet
        }.flatMap { athletes in
            athletes.allObjects.compactMap { $0 as? NSManagedObject }
        }.filter { athlete in
            attendanceStatuses[athlete.objectID] == .present
        }.unique(by: \.objectID)
    }
    
    private var availableStuntGroups: [NSManagedObject] {
        allSkills.compactMap { skill in
            skill.value(forKey: "stuntGroups") as? NSSet
        }.flatMap { groups in
            groups.allObjects.compactMap { $0 as? NSManagedObject }
        }.unique(by: \.objectID)
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Report Mistakes")
                .font(.subheadline)
                .fontWeight(.medium)
            
            MistakeTypeSelector(selectedMistakeType: $selectedMistakeType)
            
            if selectedMistakeType != nil {
                SkillSelector(
                    allSkills: allSkills,
                    selectedMistakeType: $selectedMistakeType,
                    selectedSkill: $selectedSkill
                )
            }
            
            if selectedSkill != nil {
                AthleteStuntGroupSelector(
                    selectedAthlete: $selectedAthlete,
                    selectedStuntGroup: $selectedStuntGroup,
                    availableAthletes: availableAthletes,
                    availableStuntGroups: availableStuntGroups
                )
            }
            
            if canAddMistake {
                Button("Add Mistake") {
                    addMistake()
                }
                .buttonStyle(.borderedProminent)
                .disabled(!canAddMistake)
            }
        }
    }
    
    private var canAddMistake: Bool {
        selectedMistakeType != nil &&
        selectedSkill != nil &&
        (selectedAthlete != nil || selectedStuntGroup != nil)
    }
    
    private func addMistake() {
        guard let mistakeType = selectedMistakeType,
              let skill = selectedSkill else { return }
        
        let mistake = MistakeReport(
            skill: skill,
            mistakeType: mistakeType,
            athlete: selectedAthlete as? Athlete,
            stuntGroup: selectedStuntGroup as? StuntGroup
        )
        
        onAdd(mistake)
        resetSelection()
    }
    
    private func resetSelection() {
        selectedMistakeType = nil
        selectedSkill = nil
        selectedAthlete = nil
        selectedStuntGroup = nil
    }
}

struct AthleteStuntGroupSelector: View {
    @Binding var selectedAthlete: NSManagedObject?
    @Binding var selectedStuntGroup: NSManagedObject?
    let availableAthletes: [NSManagedObject]
    let availableStuntGroups: [NSManagedObject]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Athlete/Group")
                .font(.subheadline)
                .fontWeight(.medium)
            
            Picker("Athlete", selection: $selectedAthlete) {
                Text("Choose athlete...").tag(nil as NSManagedObject?)
                ForEach(availableAthletes, id: \.objectID) { athlete in
                    Text(athlete.value(forKey: "name") as? String ?? "Unknown")
                        .tag(athlete as NSManagedObject?)
                }
            }
            .pickerStyle(MenuPickerStyle())
            
            Picker("Stunt Group", selection: $selectedStuntGroup) {
                Text("Choose group...").tag(nil as NSManagedObject?)
                ForEach(availableStuntGroups, id: \.objectID) { group in
                    Text(group.value(forKey: "name") as? String ?? "Unknown Group")
                        .tag(group as NSManagedObject?)
                }
            }
            .pickerStyle(MenuPickerStyle())
        }
    }
}

extension Array {
    func unique<T: Hashable>(by keyPath: KeyPath<Element, T>) -> [Element] {
        var seen = Set<T>()
        return filter { seen.insert($0[keyPath: keyPath]).inserted }
    }
}
