import SwiftUI
import CoreData

// MARK: - Mistake Type Selector

struct MistakeTypeSelector: View {
    @Binding var selectedMistakeType: PerformanceStatus?

    private var mistakeTypes: [PerformanceStatus] {
        PerformanceStatus.allCases.filter { $0 != .hit && $0 != .notAttempted }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Type of mistake:")
                .font(.subheadline)
                .fontWeight(.medium)
            
            Picker("Mistake Type", selection: $selectedMistakeType) {
                Text("Choose mistake type...").tag(nil as PerformanceStatus?)
                ForEach(mistakeTypes, id: \.self) { mistakeType in
                    HStack {
                        Text(mistakeType.rawValue)
                        Spacer()
                        Text("\(mistakeType.recommendedDeduction, specifier: "%.2f") pts")
                            .foregroundColor(.secondary)
                    }
                    .tag(mistakeType as PerformanceStatus?)
                }
            }
            .pickerStyle(.menu)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

// MARK: - Skill Selector

struct SkillSelector: View {
    let allSkills: [Skill]
    @Binding var selectedMistakeType: PerformanceStatus?
    @Binding var selectedSkill: Skill?

    private var filteredSkills: [Skill] {
        guard let mistakeType = selectedMistakeType else { return [] }
        if mistakeType == .athleteFall || mistakeType == .majorAthleteFall {
            return allSkills.filter { SkillType.type(for: $0) == .tumbling }
        }
        return allSkills
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Skill with mistake:")
                .font(.subheadline)
                .fontWeight(.medium)
            
            Picker("Select Skill", selection: $selectedSkill) {
                Text("Choose a skill...").tag(nil as Skill?)
                ForEach(filteredSkills, id: \.objectID) { skill in
                    Text(skill.name ?? "Unknown Skill").tag(skill as Skill?)
                }
            }
            .pickerStyle(.menu)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

// MARK: - Local Helpers

enum SkillType {
    case tumbling, stunting, jumping, dancing, other
    
    static func type(for skill: Skill) -> SkillType {
        let sectionName = skill.sectionName?.lowercased() ?? ""
        let skillName = skill.name?.lowercased() ?? ""
        
        if sectionName.contains("tumbling") || sectionName.contains("tumble") ||
           skillName.contains("tumbling") || skillName.contains("tumble") ||
           skillName.contains("roundoff") || skillName.contains("handspring") ||
           skillName.contains("tuck") || skillName.contains("walkover") ||
           skillName.contains("cartwheel") || skillName.contains("aerial") ||
           skillName.contains("standing") || skillName.contains("running") {
            return .tumbling
        } else if sectionName.contains("stunt") || sectionName.contains("pyramid") {
            return .stunting
        } else if sectionName.contains("jump") || sectionName.contains("leap") {
            return .jumping
        } else if sectionName.contains("dance") || sectionName.contains("motion") {
            return .dancing
        } else {
            return .other
        }
    }
}

#Preview("Selectors") {
    let context = PersistenceController.preview.container.viewContext
    let skill = Skill(context: context)
    skill.name = "Standing Tuck"
    @State var mistake: PerformanceStatus? = nil
    @State var selSkill: Skill? = nil
    @State var selAthlete: Athlete? = nil
    @State var statuses: [NSManagedObjectID: AttendanceStatus] = [:]
    return VStack {
        MistakeTypeSelector(selectedMistakeType: $mistake)
        SkillSelector(allSkills: [skill], selectedMistakeType: $mistake, selectedSkill: $selSkill)
        AthleteSelector(attendanceStatuses: $statuses, selectedSkill: $selSkill, selectedAthlete: $selAthlete)
    }
    .environment(\.managedObjectContext, context)
    .padding()
}
