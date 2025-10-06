import SwiftUI
import CoreData

// MARK: - Skill Quantity Editor View

struct SkillQuantityEditorView: View {
    let skill: Skill
    let skillType: SkillQuantityType
    let currentQuantity: Int
    @Binding var attemptCount: Int
    
    @EnvironmentObject var skillViewModel: SkillViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    @State private var newQuantity: Int = 1
    @State private var isLoading = false
    @State private var errorMessage: String?
    
    private var maxQuantity: Int {
        // Get team size from skill -> routine -> team -> athletes
        if let team = skill.routine?.team,
           let athletes = team.athletes as? Set<Athlete> {
            return max(athletes.count, AppConstants.QuantityLimits.minQuantity)
        }
        return AppConstants.QuantityLimits.maxQuantity
    }
    
    var body: some View {
        VStack(spacing: 24) {
            // Header
            VStack(spacing: 8) {
                Text("Edit Skill Quantity")
                    .font(.title2)
                    .fontWeight(.semibold)
                
                Text(skill.name ?? "Unknown Skill")
                    .font(.headline)
                    .foregroundColor(.secondary)
            }
            
            // Current Quantity Display
            CurrentQuantityDisplayView(
                currentQuantity: currentQuantity,
                quantityUnit: skillType.quantityUnit
            )
            
            // Quantity Editor
            VStack(spacing: 16) {
                Text("New Quantity")
                    .font(.headline)
                    .foregroundColor(.secondary)
                
                if skillType == .multiAttempt {
                    VStack(spacing: 8) {
                        HStack {
                            Button("-") {
                                if newQuantity > AppConstants.QuantityLimits.minQuantity {
                                    newQuantity -= 1
                                }
                            }
                            .buttonStyle(QuantityButtonStyle())
                            
                            Text("\(newQuantity)")
                                .font(.title)
                                .fontWeight(.bold)
                                .frame(minWidth: 60)
                            
                            Button("+") {
                                if newQuantity < maxQuantity {
                                    newQuantity += 1
                                }
                            }
                            .buttonStyle(QuantityButtonStyle())
                        }
                        
                        Text("Range: \(AppConstants.QuantityLimits.minQuantity)-\(maxQuantity) attempts")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                } else {
                    VStack(spacing: 12) {
                        Text("This skill uses \(skillType.quantityUnit) for quantity management")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                        
                        Button("Convert to Multi-Attempt") {
                            convertToMultiAttempt()
                        }
                        .buttonStyle(PrimaryButtonStyle())
                        
                        Text("Multi-attempt skills allow you to set exact quantities (\(AppConstants.QuantityLimits.minQuantity)-\(maxQuantity))")
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding()
                    .background(Color.orange.opacity(0.1))
                    .cornerRadius(AppConstants.UI.smallCornerRadius)
                }
            }
            
            // Error Message
            if let errorMessage = errorMessage {
                Text(errorMessage)
                    .font(.caption)
                    .foregroundColor(.red)
                    .padding()
                    .background(Color.red.opacity(0.1))
                    .cornerRadius(8)
            }
            
            Spacer()
            
            // Action Buttons
            VStack(spacing: 12) {
                if skillType == .multiAttempt || newQuantity > 1 {
                    Button("Update Quantity") {
                        updateAttemptCount()
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .disabled(isLoading)
                }
                
                Button("Close") {
                    dismiss()
                }
                .buttonStyle(SecondaryButtonStyle())
            }
        }
        .padding()
        .navigationTitle("Edit Quantity")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button("Cancel") {
                    dismiss()
                }
            }
        }
        .onAppear {
            newQuantity = skillType == .multiAttempt ? Int(skill.attemptCount) : currentQuantity
        }
    }
    
    private func convertToMultiAttempt() {
        isLoading = true
        errorMessage = nil
        newQuantity = 2 // Start with 2 attempts
        
        Task {
            do {
                await skillViewModel.updateSkillAttemptCount(skill, newCount: newQuantity, context: viewContext)
                await MainActor.run {
                    attemptCount = newQuantity
                    isLoading = false
                }
            } catch {
                await MainActor.run {
                    isLoading = false
                    errorMessage = "Failed to convert to multi-attempt skill: \(error.localizedDescription)"
                    newQuantity = currentQuantity
                }
            }
        }
    }
    
    private func updateAttemptCount() {
        isLoading = true
        errorMessage = nil
        
        Task {
            do {
                // If this is not a multi-attempt skill but we're setting quantity > 1, convert it
                if skillType != .multiAttempt && newQuantity > 1 {
                    // Convert to multi-attempt skill
                    await skillViewModel.updateSkillAttemptCount(skill, newCount: newQuantity, context: viewContext)
                } else if skillType == .multiAttempt {
                    // Update existing multi-attempt skill
                    await skillViewModel.updateSkillAttemptCount(skill, newCount: newQuantity, context: viewContext)
                }
                
                await MainActor.run {
                    isLoading = false
                    dismiss()
                }
            } catch {
                await MainActor.run {
                    isLoading = false
                    errorMessage = "Failed to update skill attempt count: \(error.localizedDescription)"
                }
            }
        }
    }
}

// MARK: - Quantity Editor Supporting Views

struct CurrentQuantityDisplayView: View {
    let currentQuantity: Int
    let quantityUnit: String
    
    var body: some View {
        VStack(spacing: 12) {
            Text("Current Quantity")
                .font(.headline)
                .foregroundColor(.secondary)
            
            Text("\(currentQuantity)")
                .font(.system(size: 48, weight: .bold))
                .foregroundColor(.blue)
            
            Text(quantityUnit)
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .padding()
        .background(Color.blue.opacity(0.1))
        .cornerRadius(AppConstants.UI.cornerRadius)
    }
}

