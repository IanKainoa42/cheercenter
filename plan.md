1. **Change the icon for "Assign Groups" and "Assign Athletes" to be consistent**
   - In `CheerCenter/Features/TeamManagement/Views/TeamWorkspaceView/StuntSkillCard.swift`, modify `StuntSkillCardActions`.
   - The current code is:
     ```swift
            HStack(spacing: 4) {
                Image(systemName: "plus.circle")
                Text("Assign Groups")
            }
     ```
   - We will replace `plus.circle` with `person.3.fill` to match the rest of the application that uses `person.3.fill` for "Assign Groups" (e.g. `UnifiedSkillRowView`, `ActionButtonsSection`, `AssignmentActionsView`).

2. **Check `EnhancedAthleteRowView` "Assign Skills"**
   - The current code uses `plus.circle` in a context menu:
     ```swift
            Button(action: {
                workspaceViewModel.activeSheet = .assignSkills(athlete)
            }) {
                Label(
                    "Assign Skills",
                    systemImage: "plus.circle"
                )
            }
     ```
   - It also uses `plus.circle.fill` in the `AthleteRowHeader`. We can standardise the context menu one to `plus.circle.fill`.

3. **Complete pre-commit steps to ensure proper testing, verification, review, and reflection are done.**
   - Run `pre_commit_instructions` tool and follow the steps.
   - Run all relevant tests.

4. **Submit the PR**
   - Create a PR with the title '🧩 Daily Selection Polish: Standardize assignment action icons' and the appropriate description.
