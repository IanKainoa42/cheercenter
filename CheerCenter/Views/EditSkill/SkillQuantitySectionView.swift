import SwiftUI
import CoreData

struct SkillQuantitySectionView: View {
    let skill: Skill
    let skillType: SkillQuantityType
    let currentQuantity: Int
    @Binding var attemptCount: Int
    @Binding var showingQuantityEditor: Bool
    
    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Text(NSLocalizedString("Skill Quantity", comment: "Label for skill quantity section"))
                    .font(.headline)
                    .foregroundColor(.secondary)
                
                Spacer()
                
                Button(NSLocalizedString("Edit Quantity", comment: "Button to edit skill quantity")) {
                    attemptCount = max(1, Int(skill.attemptCount))
                    showingQuantityEditor = true
                }
                .buttonStyle(SecondaryButtonStyle())
                .font(.caption)
            }
            
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(skillType.quantityLabel)
                        .font(.subheadline)
                        .fontWeight(.medium)
                    
                    Text(NSLocalizedString("Current: \(currentQuantity)", comment: "Current quantity display"))
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                VStack(alignment: .trailing, spacing: 4) {
                    Text(NSLocalizedString("\(currentQuantity)", comment: "Current quantity value"))
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(.blue)
                    
                    Text(skillType.quantityUnit)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding()
        .background(Color.blue.opacity(0.05))
        .cornerRadius(AppConstants.UI.cornerRadius)
        .padding(.horizontal)
    }
}

#Preview {
    SkillQuantitySectionView(
        skill: Skill(),
        skillType: .multiAttempt,
        currentQuantity: 3,
        attemptCount: .constant(3),
        showingQuantityEditor: .constant(false)
    )
}
