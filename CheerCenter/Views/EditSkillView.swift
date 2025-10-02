import SwiftUI
import CoreData

struct EditSkillView: View {
    let skill: Skill
    @EnvironmentObject var skillViewModel: SkillViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var selectedCategory: String
    @State private var searchText = ""
    @State private var selectedSkill: OfficialSkill?
    @State private var availableSkills: [OfficialSkill] = []
    @State private var filteredSkills: [OfficialSkill] = []
    @State private var isLoadingSkills = false
    @State private var showingQuantityEditor = false
    @State private var attemptCount: Int = 1
    
    private var categories: [String] {
        if availableSkills.isEmpty {
            // Provide default categories when skills haven't loaded yet
            return ["All", "Stunts - Release Style", "Stunts - Inversion Style", "Stunts - Twisting", "Stunts - Combination/Other", "Stunts - Dismount", "Standing Tumbling", "Running Tumbling", "Tosses"]
        }
        let allCategories = Set(availableSkills.map { $0.category })
        return ["All"] + allCategories.sorted()
    }
    
    private var teamLevel: Int {
        // Get team level from the skill's routine's team
        guard let team = skill.routine?.team else { return 1 } // Default to level 1
        return Int(team.level)
    }
    
    private var skillType: SkillType {
        // First check if this is a multi-attempt skill
        if skill.attemptCount > 1 {
            return .multiAttempt
        }
        
        // Use official skill classification methods
        guard let skillName = skill.name else { return .individual }
        
        if OfficialSkillsData.shared.isStuntSkill(skillName) || 
           OfficialSkillsData.shared.isTossSkill(skillName) {
            return .group
        } else if OfficialSkillsData.shared.isTumblingSkill(skillName) || 
                  OfficialSkillsData.shared.isJumpSkill(skillName) {
            return .individual
        } else {
            return .individual // Default to individual
        }
    }
    
    private var currentQuantity: Int {
        switch skillType {
        case .individual:
            return skill.athletes?.count ?? 0
        case .group:
            return skill.stuntGroups?.count ?? 0
        case .multiAttempt:
            return Int(skill.attemptCount)
        }
    }
    
    enum SkillType {
        case individual
        case group
        case multiAttempt
    }
    
    private var quantityLabel: String {
        switch skillType {
        case .individual:
            return "Athletes Assigned"
        case .group:
            return "Stunt Groups"
        case .multiAttempt:
            return "Attempts"
        }
    }
    
    private var quantityUnit: String {
        switch skillType {
        case .individual:
            return "athletes"
        case .group:
            return "groups"
        case .multiAttempt:
            return "attempts"
        }
    }
    
    private static func getDefaultCategory(for sectionName: String?) -> String {
        guard let sectionName = sectionName?.lowercased() else { return "All" }
        
        // Use official skill classification methods for better accuracy
        if sectionName.contains("running tumbling") {
            return "Running Tumbling"
        } else if sectionName.contains("standing tumbling") {
            return "Standing Tumbling"
        } else if sectionName.contains("stunt") {
            return "Stunts - Combination/Other"
        } else if sectionName.contains("toss") {
            return "Tosses"
        } else {
            return "All"
        }
    }
    
    private func updateFilteredSkills() {
        var filtered = availableSkills
        
        if selectedCategory != "All" {
            filtered = filtered.filter { $0.category == selectedCategory }
        }
        
        if !searchText.isEmpty {
            filtered = filtered.filter { $0.name.localizedCaseInsensitiveContains(searchText) }
        }
        
        filteredSkills = filtered
    }
    
    init(skill: Skill) {
        self.skill = skill
        self._selectedCategory = State(initialValue: Self.getDefaultCategory(for: skill.sectionName))
    }
    
    private func loadSkills() {
        guard !isLoadingSkills else { return }
        isLoadingSkills = true
        
        OfficialSkillsData.shared.getSkillsForLevel(teamLevel) { skills in
            DispatchQueue.main.async {
                self.availableSkills = skills
                self.isLoadingSkills = false
                self.updateFilteredSkills()
            }
        }
    }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Current Skill Info Header
                VStack(spacing: 8) {
                    HStack {
                        Text("Current Skill")
                            .font(.headline)
                            .foregroundColor(.secondary)
                        
                        Spacer()
                        
                        Text("Level \(teamLevel) Team")
                            .font(.caption)
                            .foregroundColor(.blue)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color.blue.opacity(0.1))
                            .cornerRadius(6)
                    }
                    
                    HStack {
                        Text(skill.name ?? "Unnamed Skill")
                            .font(.title2)
                            .fontWeight(.bold)
                        
                        if skill.isSequence {
                            Image(systemName: "arrow.triangle.2.circlepath")
                                .foregroundColor(.blue)
                        }
                    }
                    
                    Text(skill.difficulty ?? "Unknown")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 4)
                        .background(Color.gray.opacity(0.15))
                        .cornerRadius(8)
                    
                    if skill.isSequence, let _ = skill.sequenceSkills {
                        VStack(spacing: 4) {
                            Text("Sequence Skills:")
                                .font(.caption)
                                .fontWeight(.semibold)
                            
                            let skillCounts = skillViewModel.getSequenceSkillCounts(for: skill)
                            ForEach(Array(skillCounts.keys.sorted()), id: \.self) { skillName in
                                HStack {
                                    Text(skillName)
                                        .font(.caption)
                                    Spacer()
                                    Text("\(skillCounts[skillName] ?? 0)")
                                        .font(.caption)
                                        .fontWeight(.bold)
                                        .foregroundColor(.blue)
                                }
                            }
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Color.blue.opacity(0.1))
                        .cornerRadius(8)
                    }
                }
                .padding()
                .background(Color.gray.opacity(0.1))
                .cornerRadius(12)
                .padding(.horizontal)
                
                // Quantity Editing Section
                VStack(spacing: 12) {
                    HStack {
                        Text("Skill Quantity")
                            .font(.headline)
                            .foregroundColor(.secondary)
                        
                        Spacer()
                        
                        Button("Edit Quantity") {
                            attemptCount = Int(skill.attemptCount)
                            showingQuantityEditor = true
                        }
                        .font(.caption)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Color.blue.opacity(0.1))
                        .foregroundColor(.blue)
                        .cornerRadius(8)
                    }
                    
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(quantityLabel)
                                .font(.subheadline)
                                .fontWeight(.medium)
                            
                            Text("Current: \(currentQuantity)")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        
                        Spacer()
                        
                        VStack(alignment: .trailing, spacing: 4) {
                            Text("\(currentQuantity)")
                                .font(.title2)
                                .fontWeight(.bold)
                                .foregroundColor(.blue)
                            
                            Text(quantityUnit)
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                }
                .padding()
                .background(Color.blue.opacity(0.05))
                .cornerRadius(12)
                .padding(.horizontal)
                
                Divider()
                    .padding(.vertical, 8)
                
                // Skill Selection
                VStack(spacing: 16) {
                    Text("Select New Level \(teamLevel) Skill")
                        .font(.title2)
                        .fontWeight(.semibold)
                    
                    // Category Picker
                    Picker("Category", selection: $selectedCategory) {
                        ForEach(categories, id: \.self) { category in
                            Text(category)
                                .tag(category)
                        }
                    }
                    .pickerStyle(MenuPickerStyle())
                    .padding(.horizontal)
                    
                    // Search Bar
                    HStack {
                        Image(systemName: "magnifyingglass")
                            .foregroundColor(.secondary)
                        TextField("Search skills...", text: $searchText)
                    }
                    .padding()
                    .background(Color.gray.opacity(0.1))
                    .cornerRadius(10)
                    .padding(.horizontal)
                }
                .padding()
                .background(Color.clear)
                
                Divider()
                
                // Skills List
                if filteredSkills.isEmpty {
                    VStack(spacing: 20) {
                        Image(systemName: "exclamationmark.triangle")
                            .font(.system(size: 60))
                            .foregroundColor(.secondary)
                        
                        Text("No Level \(teamLevel) skills available")
                            .font(.title2)
                            .foregroundColor(.secondary)
                        
                        Text("Try adjusting your search or category filter")
                            .font(.body)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding()
                } else {
                    List(filteredSkills, id: \.name) { officialSkill in
                        SkillRowView(skill: officialSkill) {
                            selectedSkill = officialSkill
                        }
                    }
                    .listStyle(PlainListStyle())
                }
            }
            .navigationTitle("Edit Skill")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(content: {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            })
        }
        .sheet(item: $selectedSkill) { officialSkill in
            SkillReplacementConfirmationView(skill: officialSkill, currentSkill: skill) {
                dismiss()
            }
            .environmentObject(skillViewModel)
        }
        .sheet(isPresented: $showingQuantityEditor) {
            SkillQuantityEditorView(
                skill: skill,
                skillType: skillType,
                currentQuantity: currentQuantity,
                attemptCount: $attemptCount
            ) {
                showingQuantityEditor = false
            }
            .environmentObject(skillViewModel)
        }
        .onAppear {
            loadSkills()
        }
        .onChange(of: selectedCategory) {
            updateFilteredSkills()
        }
        .onChange(of: searchText) {
            updateFilteredSkills()
        }
    }
}

struct SkillReplacementConfirmationView: View {
    let skill: OfficialSkill
    let currentSkill: Skill
    let onDismiss: () -> Void
    
    @EnvironmentObject var skillViewModel: SkillViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    
    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                Text("Replace Skill")
                    .font(.title2)
                    .fontWeight(.semibold)
                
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
                .cornerRadius(12)
                
                Button("Replace Skill") {
                    var payload: [String: Any] = [
                        "name": skill.name,
                        "difficulty": skill.difficulty,
                        "isSequence": skill.isSequence
                    ]
                    if let seq = skill.sequenceSkills {
                        payload["sequenceSkills"] = seq
                    }
                    skillViewModel.replaceSkill(currentSkill, with: payload, context: viewContext)
                    onDismiss()
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.blue)
                .foregroundColor(.white)
                .cornerRadius(12)
                .padding(.horizontal)
                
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
    }
}

struct SkillQuantityEditorView: View {
    let skill: Skill
    let skillType: EditSkillView.SkillType
    let currentQuantity: Int
    @Binding var attemptCount: Int
    let onDismiss: () -> Void
    
    @EnvironmentObject var skillViewModel: SkillViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    @State private var newQuantity: Int = 1
    @State private var isLoading = false
    
    var body: some View {
        NavigationView {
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
                .cornerRadius(12)
                
                // Quantity Editor
                VStack(spacing: 16) {
                    Text("New Quantity")
                        .font(.headline)
                        .foregroundColor(.secondary)
                    
                    if skillType == .multiAttempt {
                        // Stepper for multi-attempt skills
                        VStack(spacing: 8) {
                            HStack {
                                Button("-") {
                                    if newQuantity > 1 {
                                        newQuantity -= 1
                                    }
                                }
                                .buttonStyle(QuantityButtonStyle())
                                
                                Text("\(newQuantity)")
                                    .font(.title)
                                    .fontWeight(.bold)
                                    .frame(minWidth: 60)
                                
                                Button("+") {
                                    if newQuantity < 10 {
                                        newQuantity += 1
                                    }
                                }
                                .buttonStyle(QuantityButtonStyle())
                            }
                            
                            Text("Range: 1-10 attempts")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    } else {
                        // Convert to multi-attempt or show assignment info
                        VStack(spacing: 12) {
                            Text("This skill uses \(quantityUnit) for quantity management")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.center)
                            
                            Button("Convert to Multi-Attempt") {
                                newQuantity = 2 // Start with 2 attempts
                                // Update the attempt count immediately
                                attemptCount = newQuantity
                                // Trigger the conversion by updating the skill
                                Task {
                                    await skillViewModel.updateSkillAttemptCount(skill, newCount: newQuantity, context: viewContext)
                                }
                            }
                            .buttonStyle(PrimaryButtonStyle())
                            
                            Text("Multi-attempt skills allow you to set exact quantities (1-10)")
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.center)
                        }
                        .padding()
                        .background(Color.orange.opacity(0.1))
                        .cornerRadius(8)
                    }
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
                        onDismiss()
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
    }
    
    private var quantityUnit: String {
        switch skillType {
        case .individual:
            return "athletes"
        case .group:
            return "stunt groups"
        case .multiAttempt:
            return "attempts"
        }
    }
    
    private func updateAttemptCount() {
        isLoading = true
        
        Task {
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
        }
    }
}

// MARK: - Button Styles

struct QuantityButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.title2)
            .fontWeight(.bold)
            .foregroundColor(.white)
            .frame(width: 44, height: 44)
            .background(Color.blue)
            .cornerRadius(22)
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
    }
}

struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding()
            .background(Color.blue)
            .cornerRadius(12)
            .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
    }
}

struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundColor(.blue)
            .frame(maxWidth: .infinity)
            .padding()
            .background(Color.blue.opacity(0.1))
            .cornerRadius(12)
            .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
    }
}

#Preview {
    let context = PersistenceController.shared.container.viewContext
    let skill = Skill(context: context)
    skill.id = UUID()
    skill.name = "Back Handspring"
    skill.difficulty = "Level Appropriate"
    
    return EditSkillView(skill: skill)
        .environmentObject(SkillViewModel())
}
