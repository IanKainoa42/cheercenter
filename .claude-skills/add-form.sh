#!/bin/bash
#
# add-form.sh
# CheerCenter Skill: Form Scaffold Generator
#
# Usage: ./add-form.sh <EntityName> <FeatureName> [FormType]
# Example: ./add-form.sh Athlete AthleteManagement Add
# Example: ./add-form.sh Skill SkillManagement Edit
#

set -e

if [ -z "$1" ] || [ -z "$2" ]; then
    echo "Error: Entity name and feature name required"
    echo "Usage: ./add-form.sh <EntityName> <FeatureName> [FormType]"
    echo "FormType: Add (default) or Edit"
    echo ""
    echo "Examples:"
    echo "  ./add-form.sh Video VideoAnalysis Add"
    echo "  ./add-form.sh Video VideoAnalysis Edit"
    exit 1
fi

ENTITY_NAME="$1"
ENTITY_NAME_LOWER=$(echo "$ENTITY_NAME" | awk '{print tolower($0)}')
FEATURE_NAME="$2"
FORM_TYPE="${3:-Add}"  # Default to "Add" if not specified
FORM_TYPE_LOWER=$(echo "$FORM_TYPE" | awk '{print tolower($0)}')
VIEW_NAME="${FORM_TYPE}${ENTITY_NAME}View"
VIEW_DIR="CheerCenter/Features/${FEATURE_NAME}/Views"
DATE=$(date +"%m/%d/%y")

# Ensure directory exists
mkdir -p "${VIEW_DIR}"

# Determine conditional content based on form type
if [ "$FORM_TYPE" = "Edit" ]; then
    INIT_PARAMS="${ENTITY_NAME_LOWER}: ${ENTITY_NAME}, "
    PROPERTY_LINE="    let ${ENTITY_NAME_LOWER}: ${ENTITY_NAME}"
    INIT_BODY="        self.${ENTITY_NAME_LOWER} = ${ENTITY_NAME_LOWER}"
    PRE_POPULATE="        // Pre-populate fields for Edit mode
        self._name = State(initialValue: ${ENTITY_NAME_LOWER}.name ?? \"\")"
    SAVE_METHOD="try await update${ENTITY_NAME}(name: trimmedName)"
    SUCCESS_CALLBACK="onSave?(${ENTITY_NAME_LOWER})"
    DUPLICATE_PREDICATE="        // Exclude current entity from duplicate check
        request.predicate = NSCompoundPredicate(andPredicateWithSubpredicates: [
            NSPredicate(format: \"name ==[c] %@\", name),
            NSPredicate(format: \"self != %@\", ${ENTITY_NAME_LOWER})
        ])"
    UPDATE_METHOD="
    private func update${ENTITY_NAME}(name: String) async throws {
        try await context.perform {
            ${ENTITY_NAME_LOWER}.name = name

            // TODO: Update additional properties

            try context.save()
        }
    }"
else
    INIT_PARAMS=""
    PROPERTY_LINE="    // No existing entity for Add form"
    INIT_BODY="        // Initialize empty form"
    PRE_POPULATE="        // No pre-population needed for Add mode"
    SAVE_METHOD="let ${ENTITY_NAME_LOWER} = try await create${ENTITY_NAME}(name: trimmedName)"
    SUCCESS_CALLBACK="onSave?(${ENTITY_NAME_LOWER})"
    DUPLICATE_PREDICATE=""
    UPDATE_METHOD=""
fi

# Create Form View file
cat > "${VIEW_DIR}/${VIEW_NAME}.swift" << EOF
//
//  ${VIEW_NAME}.swift
//  CheerCenter
//
//  Created by Ian Richardson on ${DATE}.
//

import SwiftUI
import CoreData

/// Form for ${FORM_TYPE_LOWER}ing ${ENTITY_NAME} entities
struct ${VIEW_NAME}: View {

    // MARK: - Environment

    @Environment(\.managedObjectContext) private var context
    @Environment(\.dismiss) private var dismiss

    // MARK: - Properties

${PROPERTY_LINE}

    // MARK: - State

    @State private var name: String = ""
    // TODO: Add more form fields as @State properties
    // Example:
    // @State private var description: String = ""
    // @State private var level: Int = 1

    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var showingError = false

    @FocusState private var focusedField: Field?

    // MARK: - Callbacks

    var onSave: ((${ENTITY_NAME}) -> Void)?

    // MARK: - Initialization

    init(${INIT_PARAMS}onSave: ((${ENTITY_NAME}) -> Void)? = nil) {
${INIT_BODY}
        self.onSave = onSave

${PRE_POPULATE}
        // TODO: Pre-populate additional fields for Edit mode
    }

    // MARK: - Body

    var body: some View {
        NavigationView {
            Form {
                mainSection

                // TODO: Add more form sections as needed
            }
            .navigationTitle("${FORM_TYPE} ${ENTITY_NAME}")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    cancelButton
                }
                ToolbarItem(placement: .confirmationAction) {
                    saveButton
                }
            }
            .alert("Error", isPresented: \$showingError) {
                Button("OK", role: .cancel) {}
            } message: {
                if let errorMessage = errorMessage {
                    Text(errorMessage)
                }
            }
            .disabled(isLoading)
        }
    }

    // MARK: - Form Sections

    private var mainSection: some View {
        Section {
            TextField("Name", text: \$name)
                .focused(\$focusedField, equals: .name)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.words)

            // TODO: Add more form fields
            // Example:
            // TextField("Description", text: \$description, axis: .vertical)
            //     .focused(\$focusedField, equals: .description)
            //     .lineLimit(3...6)
        } header: {
            Text("${ENTITY_NAME} Details")
        } footer: {
            if let errorMessage = errorMessage {
                Text(errorMessage)
                    .foregroundColor(.red)
                    .font(.caption)
            }
        }
    }

    // MARK: - Toolbar Buttons

    private var cancelButton: some View {
        Button("Cancel") {
            dismiss()
        }
        .disabled(isLoading)
    }

    private var saveButton: some View {
        Button("Save") {
            Task {
                await save${ENTITY_NAME}()
            }
        }
        .fontWeight(.bold)
        .disabled(!canSubmit || isLoading)
    }

    // MARK: - Computed Properties

    private var canSubmit: Bool {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else { return false }

        // TODO: Add additional validation

        return true
    }

    // MARK: - Actions

    private func save${ENTITY_NAME}() async {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)

        // Validate
        guard !trimmedName.isEmpty else {
            errorMessage = "${ENTITY_NAME} name cannot be empty"
            showingError = true
            return
        }

        isLoading = true
        errorMessage = nil

        do {
            // Check for duplicates
            if try await isDuplicate(name: trimmedName) {
                errorMessage = "A ${ENTITY_NAME_LOWER} with this name already exists"
                showingError = true
                isLoading = false
                return
            }

            // Create or update entity
            ${SAVE_METHOD}

            // Success callback
            ${SUCCESS_CALLBACK}

            dismiss()
        } catch {
            errorMessage = error.localizedDescription
            showingError = true
            isLoading = false
        }
    }

    // MARK: - Helper Methods

    private func isDuplicate(name: String) async throws -> Bool {
        let request = ${ENTITY_NAME}.fetchRequest()
        request.predicate = NSPredicate(format: "name ==[c] %@", name)

${DUPLICATE_PREDICATE}

        let count = try await context.perform {
            try context.count(for: request)
        }

        return count > 0
    }

    private func create${ENTITY_NAME}(name: String) async throws -> ${ENTITY_NAME} {
        return try await context.perform {
            let ${ENTITY_NAME_LOWER} = ${ENTITY_NAME}(context: context)
            ${ENTITY_NAME_LOWER}.id = UUID()
            ${ENTITY_NAME_LOWER}.name = name
            ${ENTITY_NAME_LOWER}.createdDate = Date()

            // TODO: Set additional properties
            // Example:
            // ${ENTITY_NAME_LOWER}.description = description

            try context.save()
            return ${ENTITY_NAME_LOWER}
        }
    }
${UPDATE_METHOD}

    // MARK: - Field Enum

    private enum Field: Hashable {
        case name
        // TODO: Add more fields
        // case description
    }
}

// MARK: - Preview

#Preview {
    ${VIEW_NAME}()
        .environment(\\.managedObjectContext, PersistenceController.preview.container.viewContext)
}
EOF

echo "✅ Form scaffold created successfully!"
echo ""
echo "📋 Generated file:"
echo "   ${VIEW_DIR}/${VIEW_NAME}.swift"
echo ""
echo "📝 Next steps:"
echo ""
echo "1. Open ${VIEW_NAME}.swift and customize:"
echo "   - Add @State properties for all form fields"
echo "   - Update mainSection with your form fields"
echo "   - Add validation logic in canSubmit"
echo "   - Set entity properties in create${ENTITY_NAME}()"
if [ "$FORM_TYPE" = "Edit" ]; then
    echo "   - Update properties in update${ENTITY_NAME}()"
fi
echo "   - Add Field enum cases for focus management"
echo ""
echo "2. Update parent view to present this form:"
if [ "$FORM_TYPE" = "Edit" ]; then
    echo "   .sheet(isPresented: \$showing${FORM_TYPE}${ENTITY_NAME}) {"
    echo "       ${VIEW_NAME}(${ENTITY_NAME_LOWER}: selected${ENTITY_NAME}, onSave: { _ in"
    echo "           // Handle successful update"
    echo "       })"
    echo "   }"
else
    echo "   .sheet(isPresented: \$showing${FORM_TYPE}${ENTITY_NAME}) {"
    echo "       ${VIEW_NAME}(onSave: { ${ENTITY_NAME_LOWER} in"
    echo "           // Handle successful save"
    echo "       })"
    echo "   }"
fi
echo ""
echo "3. Ensure ${ENTITY_NAME} entity exists in Core Data model with:"
echo "   - id: UUID"
echo "   - name: String"
echo "   - createdDate: Date"
echo "   - (Your custom attributes)"
echo ""
echo "4. Run SwiftLint: swiftlint --fix"
echo ""
echo "📐 Form includes:"
echo "   ✅ State management (@State properties)"
echo "   ✅ Validation (empty check, duplicate detection)"
echo "   ✅ Error handling with alert"
echo "   ✅ Loading state with disabled UI"
echo "   ✅ Focus management (@FocusState)"
echo "   ✅ Save/Cancel toolbar buttons"
echo "   ✅ Success callback (onSave)"
echo "   ✅ Async/await Core Data operations"
echo "   ✅ ${FORM_TYPE} mode-specific logic"
echo ""
