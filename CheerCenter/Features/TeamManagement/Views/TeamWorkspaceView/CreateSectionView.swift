import CoreData
import SwiftUI

struct CreateSectionView: View {
    let routine: Routine?
    let onComplete: (String) -> Void
    
    @Environment(\.dismiss) private var dismiss
    @State private var sectionName = ""
    @State private var errorMessage: String?
    
    private let commonSectionNames = [
        "Opening", "Standing Tumbling 1", "Standing Tumbling 2",
        "Running Tumbling 1", "Running Tumbling 2", "Tosses",
        "Jumps", "Stunts", "Pyramid 1", "Pyramid 2", "Dance"
    ]
    
    var body: some View {
        NavigationStack {
            List {
                SwiftUI.Section("Section Name") {
                    TextField("Enter section name", text: $sectionName)
                        .autocapitalization(.words)
                }
                
                SwiftUI.Section("Common Sections") {
                    ForEach(commonSectionNames, id: \.self) { name in
                        Button(action: {
                            sectionName = name
                        }) {
                            HStack {
                                Text(name)
                                    .foregroundColor(.primary)
                                if sectionName == name {
                                    Spacer()
                                    Image(systemName: "checkmark")
                                        .foregroundColor(.blue)
                                }
                            }
                        }
                    }
                }
                
                if let errorMessage {
                    SwiftUI.Section {
                        Text(errorMessage)
                            .foregroundColor(.red)
                    }
                }
            }
            .navigationTitle("New Section")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") {
                        createSection()
                    }
                    .disabled(sectionName.isEmpty)
                }
            }
        }
    }
    
    private func createSection() {
        guard routine != nil, !sectionName.isEmpty else {
            errorMessage = "Please enter a valid section name."
            return
        }
        
        // The logic for creating a section is handled by adding a skill to it.
        // Here, we just pass the chosen name back.
        onComplete(sectionName)
        dismiss()
    }
}