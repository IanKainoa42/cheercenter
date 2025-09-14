import SwiftUI
import CoreData

struct EditSectionView: View {
    let section: NSManagedObject
    @Environment(\.dismiss) private var dismiss
    // @StateObject private var routineViewModel = RoutineViewModel() // Removed unused dependency
    @State private var sectionNumber: Int
    @State private var selectedSectionType: SectionType
    @State private var customSectionName: String = ""
    @State private var isCustomSection: Bool = false
    
    enum SectionType: String, CaseIterable, Identifiable {
        case opening = "Opening"
        case standingTumbling1 = "Standing Tumbling 1"
        case standingTumbling2 = "Standing Tumbling 2"
        case runningTumbling1 = "Running Tumbling 1"
        case runningTumbling2 = "Running Tumbling 2"
        case tosses = "Tosses"
        case jumps = "Jumps"
        case stunts = "Stunts"
        case maxStunt = "Max Stunt"
        case pyramid1 = "Pyramid 1"
        case pyramid2 = "Pyramid 2"
        case dance = "Dance"
        case custom = "Custom"
        
        var id: String { rawValue }
        
        var isJumpSection: Bool {
            return self == .jumps
        }
    }
    
    init(section: NSManagedObject) {
        self.section = section
        // Extract number from section name like "Section 1" -> 1
        let sectionName = section.value(forKey: "name") as? String ?? "Section 1"
        let number = Int(sectionName.replacingOccurrences(of: "Section ", with: "")) ?? 1
        self._sectionNumber = State(initialValue: number)
        
        // Determine section type from current name
        let currentType = Self.determineSectionType(from: sectionName)
        self._selectedSectionType = State(initialValue: currentType)
        
        // Set custom name if it's a custom section
        if currentType == .custom {
            self._customSectionName = State(initialValue: sectionName)
            self._isCustomSection = State(initialValue: true)
        }
    }
    
    private static func determineSectionType(from sectionName: String) -> SectionType {
        let name = sectionName.lowercased()
        
        if name.contains("opening") {
            return .opening
        } else if name.contains("standing tumbling 1") || name.contains("standing tumbling") {
            return .standingTumbling1
        } else if name.contains("standing tumbling 2") {
            return .standingTumbling2
        } else if name.contains("running tumbling 1") || name.contains("running tumbling") {
            return .runningTumbling1
        } else if name.contains("running tumbling 2") {
            return .runningTumbling2
        } else if name.contains("toss") {
            return .tosses
        } else if name.contains("jump") {
            return .jumps
        } else if name.contains("stunt") && name.contains("max") {
            return .maxStunt
        } else if name.contains("stunt") {
            return .stunts
        } else if name.contains("pyramid 1") || name.contains("pyramid") {
            return .pyramid1
        } else if name.contains("pyramid 2") {
            return .pyramid2
        } else if name.contains("dance") {
            return .dance
        } else {
            return .custom
        }
    }
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    // Section Type Selection
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Section Type")
                            .font(.headline)
                        
                        Picker("Section Type", selection: $selectedSectionType) {
                            ForEach(SectionType.allCases) { type in
                                Text(type.rawValue).tag(type)
                            }
                        }
                        .pickerStyle(MenuPickerStyle())
                        .padding()
                        .background(Color.gray.opacity(0.1))
                        .cornerRadius(8)
                        
                        if selectedSectionType.isJumpSection {
                            Text("Jump sections have specialized jump skill options")
                                .font(.caption)
                                .foregroundColor(.blue)
                        }
                    }
                    .padding(.horizontal)
                    .onChange(of: selectedSectionType) { _, newType in
                        isCustomSection = (newType == .custom)
                        if newType != .custom {
                            customSectionName = ""
                        }
                    }
                    
                    // Custom Section Name (only shown for custom type)
                    if isCustomSection {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Custom Section Name")
                                .font(.headline)
                            
                            TextField("Enter section name", text: $customSectionName)
                                .textFieldStyle(RoundedBorderTextFieldStyle())
                        }
                        .padding(.horizontal)
                    }
                    
                    // Section Number
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Section Number")
                            .font(.headline)
                        
                        Stepper("Section \(sectionNumber)", value: $sectionNumber, in: 1...20)
                            .padding()
                            .background(Color.gray.opacity(0.1))
                            .cornerRadius(8)
                    }
                    .padding(.horizontal)
                    
                    // Section Order
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Section Order")
                            .font(.headline)
                        
                        Text("Order: \(section.value(forKey: "order") as? Int16 ?? 0)")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        
                        Text("Reorder sections from the Routine screen using the Edit button.")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding()
                        .background(Color.gray.opacity(0.1))
                    .cornerRadius(8)
                    .padding(.horizontal)
                    
                    // Warning for section type changes
                    if selectedSectionType.isJumpSection != isCurrentlyJumpSection {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Image(systemName: "exclamationmark.triangle")
                                    .foregroundColor(.orange)
                                Text("Section Type Change")
                                    .font(.headline)
                                    .foregroundColor(.orange)
                            }
                            
                            Text(selectedSectionType.isJumpSection ? 
                                 "Converting to a jump section will replace current skills with jump-specific options." :
                                 "Converting from a jump section will allow adding any type of skills.")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        .padding()
                        .background(Color.orange.opacity(0.1))
                        .cornerRadius(8)
                        .padding(.horizontal)
                    }
                }
                .padding(.vertical)
            }
            .navigationTitle("Edit Section")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveChanges()
                    }
                }
            }
        }
    }
    
    private var isCurrentlyJumpSection: Bool {
        return (section.value(forKey: "name") as? String ?? "").lowercased().contains("jump")
    }
    
    private func saveChanges() {
        // Update section name based on selected type
        if isCustomSection && !customSectionName.isEmpty {
            section.setValue(customSectionName, forKey: "name")
        } else {
            section.setValue(selectedSectionType.rawValue, forKey: "name")
        }
        
        // Handle conversion between jump and regular sections
        let wasJumpSection = isCurrentlyJumpSection
        let willBeJumpSection = selectedSectionType.isJumpSection
        
        if wasJumpSection != willBeJumpSection {
            handleSectionTypeConversion(fromJump: wasJumpSection, toJump: willBeJumpSection)
        }
        
        do {
            try section.managedObjectContext?.save()
            print("Data Operation: UPDATE Section - SUCCESS - name=\(section.value(forKey: "name") as? String ?? ""), changedType=\(willBeJumpSection != wasJumpSection)")
            dismiss()
        } catch {
            print("CoreData Error: Failed to save section - \(error.localizedDescription)")
        }
    }
    
    private func handleSectionTypeConversion(fromJump: Bool, toJump: Bool) {
        guard let skills = section.value(forKey: "skills") as? NSSet else { return }
        
        if fromJump && !toJump {
            // Converting FROM jump section - clear jump skills
            clearJumpSkills(from: skills)
        } else if !fromJump && toJump {
            // Converting TO jump section - clear non-jump skills and add default jumps
            clearNonJumpSkills(from: skills)
            addDefaultJumps()
        }
    }
    
    private func clearJumpSkills(from skills: NSSet) {
        let jumpNames = Set(JumpOption.allCases.map { $0.displayName.uppercased() })
        var deletedCount = 0
        for skill in skills {
            if let skillObj = skill as? NSManagedObject,
               let skillName = skillObj.value(forKey: "name") as? String,
               jumpNames.contains(skillName.uppercased()) {
                section.managedObjectContext?.delete(skillObj)
                deletedCount += 1
            }
        }
        if deletedCount > 0 {
            print("Data Operation: DELETE Skill - SUCCESS - count=\(deletedCount), reason=Remove jump skills when converting from jump section")
        }
    }
    
    private func clearNonJumpSkills(from skills: NSSet) {
        let jumpNames = Set(JumpOption.allCases.map { $0.displayName.uppercased() })
        var deletedCount = 0
        for skill in skills {
            if let skillObj = skill as? NSManagedObject,
               let skillName = skillObj.value(forKey: "name") as? String,
               !jumpNames.contains(skillName.uppercased()) {
                section.managedObjectContext?.delete(skillObj)
                deletedCount += 1
            }
        }
        if deletedCount > 0 {
            print("Data Operation: DELETE Skill - SUCCESS - count=\(deletedCount), reason=Remove non-jump skills when converting to jump section")
        }
    }
    
    private func addDefaultJumps() {
        let defaultJumps: [String] = ["Toe Touch", "Pike Jump", "Front Hurdler (L)"]
        guard let context = section.managedObjectContext else { return }
        
        var createdCount = 0
        for jumpName in defaultJumps {
            let skillEntity = NSEntityDescription.entity(forEntityName: "Skill", in: context)!
            let skill = NSManagedObject(entity: skillEntity, insertInto: context)
            skill.setValue(UUID(), forKey: "id")
            skill.setValue(jumpName, forKey: "name")
            skill.setValue("Advanced Level Appropriate", forKey: "difficulty")
            skill.setValue(false, forKey: "isSequence")
            skill.setValue(section, forKey: "section")
            createdCount += 1
        }
        if createdCount > 0 {
            print("Data Operation: CREATE Skill - SUCCESS - count=\(createdCount), category=Jumps, default=true")
        }
    }
}

// MARK: - JumpOption Enum (matching SectionDetailView)
private enum JumpOption: String, CaseIterable, Identifiable {
    case toeTouch
    case pike
    case frontHurdlerLeft
    case frontHurdlerRight
    
    var id: String { rawValue }
    
    var displayName: String {
        switch self {
        case .toeTouch: return "Toe Touch"
        case .pike: return "Pike Jump"
        case .frontHurdlerLeft: return "Front Hurdler (L)"
        case .frontHurdlerRight: return "Front Hurdler (R)"
        }
    }
}

#Preview {
    // Create a mock context for preview
    let context = NSManagedObjectContext(concurrencyType: .mainQueueConcurrencyType)
    let sectionEntity = NSEntityDescription.entity(forEntityName: "Section", in: context)!
    let section = NSManagedObject(entity: sectionEntity, insertInto: context)
    section.setValue(UUID(), forKey: "id")
    section.setValue("Opening", forKey: "name")
    section.setValue(0, forKey: "order")
    
    return EditSectionView(section: section)
}
