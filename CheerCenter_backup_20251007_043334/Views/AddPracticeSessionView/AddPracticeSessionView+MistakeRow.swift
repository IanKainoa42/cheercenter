import SwiftUI

/// A view that displays a reported mistake with details and removal option
struct AddPracticeSessionViewMistakeRow: View {
    let mistake: MistakeReport
    let onRemove: () -> Void
    
    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(mistake.skill.name ?? "Unknown Skill")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                
                Text(mistake.mistakeType.rawValue)
                    .font(.caption)
                    .foregroundColor(mistake.mistakeType.color)
                
                if let athlete = mistake.athlete {
                    Text(AthleteNameFormatter.shortName(for: athlete))
                        .font(.caption2)
                        .foregroundColor(.secondary)
                } else if let group = mistake.stuntGroup {
                    Text(group.name ?? "Group")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
            
            Spacer()
            
            VStack(alignment: .trailing, spacing: 4) {
                Text("\(mistake.deduction, specifier: "%.2f") pts")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(.red)
                
                Button(action: onRemove) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.red)
                        .font(.title3)
                }
                .accessibilityLabel("Remove mistake")
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(UIColor.tertiarySystemBackground))
        )
    }
}

#Preview("Mistake Row") {
    let context = PersistenceController.preview.container.viewContext
    let skill = Skill(context: context)
    skill.name = "Standing Tuck"
    let mistake = MistakeReport(skill: skill, mistakeType: .athleteFall, athlete: nil)
    return AddPracticeSessionViewMistakeRow(mistake: mistake, onRemove: {})
        .environment(\.managedObjectContext, context)
        .padding()
}
