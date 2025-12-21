import Foundation
import SwiftUI

struct WizardSkillPickerView: View {
    let onSelect: (OfficialSkill) -> Void
    @StateObject private var viewModel: OfficialSkillPickerViewModel
    @Environment(\.dismiss) private var dismiss

    init(teamLevel: Int, onSelect: @escaping (OfficialSkill) -> Void) {
        self.onSelect = onSelect
        self._viewModel = StateObject(wrappedValue: OfficialSkillPickerViewModel(teamLevel: teamLevel))
    }

    var body: some View {
        NavigationStack {
            Group {
                if viewModel.isLoading {
                    VStack(spacing: 12) {
                        ProgressView()
                        Text("Loading level \(viewModel.teamLevel) skills...")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                } else if viewModel.allSkills.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "exclamationmark.triangle")
                            .font(.title)
                            .foregroundColor(.secondary)
                        Text("No skills found for Level \(viewModel.teamLevel)")
                            .font(.headline)
                    }
                } else {
                    List {
                        ForEach(viewModel.groupedSkills, id: \.category) { group in
                            SwiftUI.Section(header: Text(group.category)) {
                                ForEach(group.skills) { skill in
                                    Button(action: {
                                        onSelect(skill)
                                        dismiss()
                                    }) {
                                        HStack {
                                            VStack(alignment: .leading, spacing: 4) {
                                                Text(skill.name)
                                                    .font(.body)
                                                Text(skill.difficulty)
                                                    .font(.caption)
                                                    .foregroundColor(.secondary)
                                            }
                                            Spacer()
                                            Image(systemName: "plus.circle")
                                                .foregroundColor(.blue)
                                        }
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                    .searchable(text: $viewModel.searchText, prompt: "Search skills")
                }
            }
            .navigationTitle("Select Official Skill")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
        }
        .task {
            await viewModel.loadSkills()
        }
    }
}
