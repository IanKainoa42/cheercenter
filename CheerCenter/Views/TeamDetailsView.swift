import SwiftUI
import CoreData

struct TeamDetailsView: View {
    let team: Team
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    
    @State private var teamName = ""
    @State private var selectedLevel = 1
    @State private var selectedDivision = ""
    @State private var selectedAgeCategory = ""
    @State private var selectedTier = ""
    @State private var selectedAgeDivision = ""
    @State private var selectedSizeClass = ""
    @State private var isLoading = false
    @State private var errorMessage: String?
    @FocusState private var isTextFieldFocused: Bool
    
    let availableLevels = Array(1...7)
    let availableDivisions = ["Elite Club", "Elite International", "Prep", "Novice", "CheerABILITIES", "Worlds"]
    let availableAgeCategories = ["Mini", "Youth", "Junior", "Senior", "International", "Open", "Other"]
    let availableTiers = ["Elite", "Premier", "Worlds", "Open", "Other"]
    let availableAgeDivisions = ["Tiny", "Mini", "Youth", "Youth Flex", "Junior", "Junior Flex", "Senior", "Senior Open", "Senior Open Coed", "U16", "U16 Coed", "U18", "U18 Coed", "International Open", "EA Novice", "EA Intermediate", "EA Elite", "Senior Coed", "U18 NT", "U18 Coed NT"]
    let availableSizeClasses = ["Small (5–22)", "Medium (23–30)", "Large (31–38)", "XSmall (5–16)", "Small (17–22)", "Medium (23–30)", "Large (31–38)", "Small (16–24)", "Medium (25–30)"]
    
    var canSubmit: Bool {
        !teamName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !isLoading
    }
    
    var body: some View {
        NavigationView {
            SwiftUI.Form {
                SwiftUI.Section("Team Information") {
                    TextField("Team Name", text: $teamName)
                        .textInputAutocapitalization(.words)
                        .autocorrectionDisabled()
                        .submitLabel(.done)
                        .focused($isTextFieldFocused)
                        .onSubmit {
                            if canSubmit {
                                Task {
                                    await saveTeam()
                                }
                            }
                        }
                }
                
                SwiftUI.Section("Competition Details") {
                    Picker("Level", selection: $selectedLevel) {
                        ForEach(availableLevels, id: \.self) { level in
                            Text("Level \(level)").tag(level)
                        }
                    }
                    .pickerStyle(MenuPickerStyle())
                    
                    Picker("Division", selection: $selectedDivision) {
                        Text("Select Division").tag("")
                        ForEach(availableDivisions, id: \.self) { division in
                            Text(division).tag(division)
                        }
                    }
                    .pickerStyle(MenuPickerStyle())
                    
                    Picker("Age Category", selection: $selectedAgeCategory) {
                        Text("Select Age Category").tag("")
                        ForEach(availableAgeCategories, id: \.self) { category in
                            Text(category).tag(category)
                        }
                    }
                    .pickerStyle(MenuPickerStyle())
                    
                    Picker("Tier", selection: $selectedTier) {
                        Text("Select Tier").tag("")
                        ForEach(availableTiers, id: \.self) { tier in
                            Text(tier).tag(tier)
                        }
                    }
                    .pickerStyle(MenuPickerStyle())
                    
                    Picker("Age Division", selection: $selectedAgeDivision) {
                        Text("Select Age Division").tag("")
                        ForEach(availableAgeDivisions, id: \.self) { ageDivision in
                            Text(ageDivision).tag(ageDivision)
                        }
                    }
                    .pickerStyle(MenuPickerStyle())
                    
                    Picker("Size Class", selection: $selectedSizeClass) {
                        Text("Select Size Class").tag("")
                        ForEach(availableSizeClasses, id: \.self) { sizeClass in
                            Text(sizeClass).tag(sizeClass)
                        }
                    }
                    .pickerStyle(MenuPickerStyle())
                }
                
                SwiftUI.Section("Team Statistics") {
                    HStack {
                        Text("Athletes")
                        Spacer()
                        Text("\(team.athletes?.count ?? 0)")
                            .foregroundColor(.secondary)
                    }
                    
                    HStack {
                        Text("Stunt Groups")
                        Spacer()
                        Text("\(team.stuntGroups?.count ?? 0)")
                            .foregroundColor(.secondary)
                    }
                    
                    HStack {
                        Text("Practice Sessions")
                        Spacer()
                        Text("\(team.practiceSessions?.count ?? 0)")
                            .foregroundColor(.secondary)
                    }
                    
                    HStack {
                        Text("Has Routine")
                        Spacer()
                        Text(team.routine != nil ? "Yes" : "No")
                            .foregroundColor(team.routine != nil ? .green : .secondary)
                    }
                }
                
                if let createdDate = team.createdDate {
                    SwiftUI.Section("Created") {
                        HStack {
                            Text("Date Created")
                            Spacer()
                            Text(createdDate, style: .date)
                                .foregroundColor(.secondary)
                        }
                    }
                }
            }
            .navigationTitle("Team Details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") {
                        Task {
                            await saveTeam()
                        }
                    }
                    .disabled(!canSubmit)
                }
            }
            .onAppear {
                loadTeamData()
            }
            .alert("Error", isPresented: .constant(errorMessage != nil)) {
                Button("OK") {
                    errorMessage = nil
                }
            } message: {
                if let errorMessage = errorMessage {
                    Text(errorMessage)
                }
            }
        }
    }
    
    private func loadTeamData() {
        teamName = team.name ?? ""
        selectedLevel = Int(team.level)
        selectedDivision = team.division ?? ""
        selectedAgeCategory = team.ageCategory ?? ""
        selectedTier = team.tier ?? ""
        selectedAgeDivision = team.ageDivision ?? ""
        selectedSizeClass = team.sizeClass ?? ""
    }
    
    private func saveTeam() async {
        guard canSubmit else {
            errorMessage = "Please enter a team name"
            return
        }
        
        isLoading = true
        errorMessage = nil
        
        do {
            team.name = teamName.trimmingCharacters(in: .whitespacesAndNewlines)
            team.level = Int16(selectedLevel)
            team.division = selectedDivision.isEmpty ? nil : selectedDivision
            team.ageCategory = selectedAgeCategory.isEmpty ? nil : selectedAgeCategory
            team.tier = selectedTier.isEmpty ? nil : selectedTier
            team.ageDivision = selectedAgeDivision.isEmpty ? nil : selectedAgeDivision
            team.sizeClass = selectedSizeClass.isEmpty ? nil : selectedSizeClass
            
            try viewContext.save()
            dismiss()
        } catch {
            errorMessage = "Failed to save team: \(error.localizedDescription)"
        }
        
        isLoading = false
    }
}

#Preview {
    let context = PersistenceController.preview.container.viewContext
    let team = Team(context: context)
    team.name = "Sample Team"
    team.level = 2
    team.division = "All Star"
    team.ageCategory = "Senior"
    team.createdDate = Date()
    
    return TeamDetailsView(team: team)
        .environment(\.managedObjectContext, context)
}
