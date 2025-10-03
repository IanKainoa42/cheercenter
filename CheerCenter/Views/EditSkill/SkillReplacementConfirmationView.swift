import SwiftUI
import CoreData

// MARK: - Skill Replacement Confirmation View

struct SkillReplacementConfirmationView: View {
    let skill: OfficialSkill
    let currentSkill: Skill
    let onDismiss: () -> Void
    
    @EnvironmentObject var skillViewModel: SkillViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    @State private var isReplacing = false
    @State private var errorMessage: String?
    
    var body: some View {
        VStack(spacing: 20) {
            Text("Replace Skill")
                .font(.title2)
                .fontWeight(.semibold)
            
            // Warning message
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundColor(.orange)
                    Text("Warning")
                        .font(.headline)
                        .foregroundColor(.orange)
                }
                
                Text("This will replace the current skill and may affect existing athlete assignments.")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            .padding()
            .background(Color.orange.opacity(0.1))
            .cornerRadius(AppConstants.UI.smallCornerRadius)
            
            VStack(alignment: .leading, spacing: 12) {
                Text("Current Skill:")
                    .font(.headline)
                    .foregroundColor(.secondary)
                
                Text(currentSkill.name ?? "Unknown")
                    .font(.body)
                    .padding(.bottom, 8)
                
                Text("New Skill:")
                    .font(.headline)
                    .foregroundColor(.secondary)
                
                Text(skill.name)
                    .font(.body)
                    .fontWeight(.medium)
                
                Text("Difficulty: \(skill.difficulty)")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                
                Text("Category: \(skill.category)")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                
                if skill.isSequence, let sequenceSkills = skill.sequenceSkills {
                    Text("Sequence: \(sequenceSkills)")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
            }
            .padding()
            .background(Color.gray.opacity(0.1))
            .cornerRadius(AppConstants.UI.cornerRadius)
            
            // Error Message
            if let errorMessage = errorMessage {
                Text(errorMessage)
                    .font(.caption)
                    .foregroundColor(.red)
                    .padding()
                    .background(Color.red.opacity(0.1))
                    .cornerRadius(AppConstants.UI.smallCornerRadius)
            }
            
            Button("Replace Skill") {
                replaceSkill()
            }
            .buttonStyle(PrimaryButtonStyle())
            .disabled(isReplacing)
            
            Spacer()
        }
        .padding()
        .navigationTitle("Confirm")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(content: {
            ToolbarItem(placement: .navigationBarLeading) {
                Button("Cancel") {
                    dismiss()
                }
            }
        })
    }
    
    private func replaceSkill() {
        isReplacing = true
        errorMessage = nil
        
        Task {
            do {
                var payload: [String: Any] = [
                    "name": skill.name,
                    "difficulty": skill.difficulty,
                    "isSequence": skill.isSequence
                ]
                if let seq = skill.sequenceSkills {
                    payload["sequenceSkills"] = seq
                }
                
                await skillViewModel.replaceSkill(currentSkill, with: payload, context: viewContext)
                
                await MainActor.run {
                    isReplacing = false
                    onDismiss()
                }
            } catch {
                await MainActor.run {
                    isReplacing = false
                    errorMessage = "Failed to replace skill: \(error.localizedDescription)"
                }
            }
        }
    }
}
