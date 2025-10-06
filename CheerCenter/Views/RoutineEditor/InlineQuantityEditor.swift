//
//  InlineQuantityEditor.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import CoreData
import Foundation
import SwiftUI

/// Simple inline quantity editor that can be embedded directly in skill inspector panels
struct InlineQuantityEditor: View {
    let skill: Skill
    @EnvironmentObject var skillViewModel: SkillViewModel
    @Environment(\.managedObjectContext)
    private var viewContext
    
    @State private var currentQuantity: Int
    @State private var isEditing = false
    @State private var isLoading = false
    @State private var errorMessage: String?
    
    private var skillType: SkillQuantityType {
        SkillTypeService.shared.determineSkillType(for: skill)
    }
    
    private var maxQuantity: Int {
        // Get team size from skill -> routine -> team -> athletes
        if let team = skill.routine?.team,
           let athletes = team.athletes as? Set<Athlete> {
            return max(athletes.count, AppConstants.QuantityLimits.minQuantity)
        }
        return AppConstants.QuantityLimits.maxQuantity
    }
    
    private var minQuantity: Int {
        AppConstants.QuantityLimits.minQuantity
    }
    
    init(skill: Skill) {
        self.skill = skill
        self._currentQuantity = State(initialValue: Int(skill.attemptCount))
    }
    
    var body: some View {
        VStack(spacing: 12) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Quantity")
                        .font(.headline)
                        .foregroundColor(.secondary)
                    
                    Text(skillType.quantityUnit)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                // Edit toggle button
                Button(isEditing ? "Done" : "Edit") {
                    if isEditing {
                        saveQuantity()
                    } else {
                        isEditing = true
                    }
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .disabled(isLoading)
            }
            
            // Quantity display/editor
            if isEditing {
                editingView
            } else {
                displayView
            }
            
            // Error message
            if let errorMessage = errorMessage {
                Text(errorMessage)
                    .font(.caption)
                    .foregroundColor(.red)
                    .padding(.horizontal)
            }
        }
        .padding()
        .background(Color.blue.opacity(0.05))
        .cornerRadius(12)
    }
    
    private var displayView: some View {
        HStack {
            Text("\(currentQuantity)")
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(.blue)
            
            Spacer()
            
            Text(skillType.quantityUnit)
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
    }
    
    private var editingView: some View {
        VStack(spacing: 8) {
            // Stepper controls
            HStack(spacing: 16) {
                Button(action: decrementQuantity) {
                    Image(systemName: "minus")
                        .font(.title2)
                        .fontWeight(.semibold)
                }
                .buttonStyle(QuantityStepperButtonStyle())
                .disabled(currentQuantity <= minQuantity || isLoading)
                
                Text("\(currentQuantity)")
                    .font(.title)
                    .fontWeight(.bold)
                    .frame(minWidth: 60)
                
                Button(action: incrementQuantity) {
                    Image(systemName: "plus")
                        .font(.title2)
                        .fontWeight(.semibold)
                }
                .buttonStyle(QuantityStepperButtonStyle())
                .disabled(currentQuantity >= maxQuantity || isLoading)
            }
            
            // Range info
            Text("Range: \(minQuantity)-\(maxQuantity)")
                .font(.caption)
                .foregroundColor(.secondary)
        }
    }
    
    private func incrementQuantity() {
        guard currentQuantity < maxQuantity else { return }
        currentQuantity += 1
    }
    
    private func decrementQuantity() {
        guard currentQuantity > minQuantity else { return }
        currentQuantity -= 1
    }
    
    private func saveQuantity() {
        guard currentQuantity != Int(skill.attemptCount) else {
            isEditing = false
            return
        }
        
        isLoading = true
        errorMessage = nil
        
        Task {
            do {
                await skillViewModel.updateSkillAttemptCount(skill, newCount: currentQuantity, context: viewContext)
                
                await MainActor.run {
                    isLoading = false
                    isEditing = false
                }
            } catch {
                await MainActor.run {
                    isLoading = false
                    errorMessage = "Failed to update quantity: \(error.localizedDescription)"
                    // Reset to original value on error
                    currentQuantity = Int(skill.attemptCount)
                }
            }
        }
    }
}

// MARK: - Supporting Styles

private struct QuantityStepperButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundColor(.white)
            .frame(width: 44, height: 44)
            .background(
                Circle()
                    .fill(configuration.isPressed ? Color.blue.opacity(0.8) : Color.blue)
            )
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
    }
}

#Preview {
    InlineQuantityEditorPreview()
}

private struct InlineQuantityEditorPreview: View {
    let context: NSManagedObjectContext
    let skill: Skill

    init() {
        let context = PersistenceController.shared.container.viewContext
        self.context = context
        let skill = Skill(context: context)
        skill.id = UUID()
        skill.name = "Back Handspring"
        skill.difficulty = "Level Appropriate"
        skill.attemptCount = 2
        self.skill = skill
    }

    var body: some View {
        InlineQuantityEditor(skill: skill)
            .environment(\.managedObjectContext, context)
            .environmentObject(SkillViewModel())
            .padding()
    }
}
