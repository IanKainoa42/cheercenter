import SwiftUI
import CoreData
import Foundation

// MARK: - Skill Quantity Editor View

struct SkillQuantityEditorView: View {
    let skill: Skill
    let skillType: SkillQuantityType
    let currentQuantity: Int
    @Binding var attemptCount: Int
    let onDismiss: () -> Void
    
    @EnvironmentObject var skillViewModel: SkillViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    @State private var newQuantity: Int = 1
    @State private var isLoading = false
    @State private var errorMessage: String?
    
    var body: some View {
        NavigationView {
            VStack(spacing: 24) {
                // Header
                QuantityEditorHeaderView(skill: skill)
                
                // Current Quantity Display
                CurrentQuantityDisplayView(
                    currentQuantity: currentQuantity,
                    quantityUnit: skillType.quantityUnit
                )
                
                // Quantity Editor
                QuantityEditorContentView(
                    skillType: skillType,
                    newQuantity: $newQuantity,
                    quantityUnit: skillType.quantityUnit,
                    onConvertToMultiAttempt: convertToMultiAttempt
                )
                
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
                QuantityEditorActionButtons(
                    skillType: skillType,
                    newQuantity: newQuantity,
                    isLoading: isLoading,
                    onUpdateQuantity: updateAttemptCount,
                    onClose: onDismiss
                )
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
                    onDismiss()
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

struct QuantityEditorHeaderView: View {
    let skill: Skill
    
    var body: some View {
        VStack(spacing: 8) {
            Text("Edit Skill Quantity")
                .font(.title2)
                .fontWeight(.semibold)
            
            Text(skill.name ?? "Unknown Skill")
                .font(.headline)
                .foregroundColor(.secondary)
        }
    }
}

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

struct QuantityEditorContentView: View {
    let skillType: SkillQuantityType
    @Binding var newQuantity: Int
    let quantityUnit: String
    let onConvertToMultiAttempt: () -> Void
    
    var body: some View {
        VStack(spacing: 16) {
            Text("New Quantity")
                .font(.headline)
                .foregroundColor(.secondary)
            
            if skillType == .multiAttempt {
                MultiAttemptQuantityEditor(newQuantity: $newQuantity)
            } else {
                IndividualGroupQuantityEditor(
                    quantityUnit: quantityUnit,
                    onConvertToMultiAttempt: onConvertToMultiAttempt
                )
            }
        }
    }
}

struct MultiAttemptQuantityEditor: View {
    @Binding var newQuantity: Int
    
    var body: some View {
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
                    if newQuantity < AppConstants.QuantityLimits.maxQuantity {
                        newQuantity += 1
                    }
                }
                .buttonStyle(QuantityButtonStyle())
            }
            
            Text("Range: \(AppConstants.QuantityLimits.minQuantity)-\(AppConstants.QuantityLimits.maxQuantity) attempts")
                .font(.caption)
                .foregroundColor(.secondary)
        }
    }
}

struct IndividualGroupQuantityEditor: View {
    let quantityUnit: String
    let onConvertToMultiAttempt: () -> Void
    
    var body: some View {
        VStack(spacing: 12) {
            Text("This skill uses \(quantityUnit) for quantity management")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
            
            Button("Convert to Multi-Attempt") {
                onConvertToMultiAttempt()
            }
            .buttonStyle(PrimaryButtonStyle())
            
            Text("Multi-attempt skills allow you to set exact quantities (\(AppConstants.QuantityLimits.minQuantity)-\(AppConstants.QuantityLimits.maxQuantity))")
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding()
        .background(Color.orange.opacity(0.1))
        .cornerRadius(AppConstants.UI.smallCornerRadius)
    }
}

struct QuantityEditorActionButtons: View {
    let skillType: SkillQuantityType
    let newQuantity: Int
    let isLoading: Bool
    let onUpdateQuantity: () -> Void
    let onClose: () -> Void
    
    var body: some View {
        VStack(spacing: 12) {
            if skillType == .multiAttempt || newQuantity > 1 {
                Button("Update Quantity") {
                    onUpdateQuantity()
                }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(isLoading)
            }
            
            Button("Close") {
                onClose()
            }
            .buttonStyle(SecondaryButtonStyle())
        }
    }
}
