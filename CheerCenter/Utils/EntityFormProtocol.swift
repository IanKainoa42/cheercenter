import SwiftUI
import CoreData

// MARK: - Entity Form Protocol

protocol EntityFormProtocol: ObservableObject {
    associatedtype EntityType: NSManagedObject
    
    // Form state
    var isLoading: Bool { get }
    var errorMessage: String? { get }
    var canSubmit: Bool { get }
    
    // Form data
    var formData: [String: Any] { get set }
    
    // Actions
    func prepareForAdd()
    func prepareForEdit(_ entity: EntityType)
    func save() async
    func resetForm()
    func clearError()
    
    // Validation
    func validateForm() -> Bool
}

// MARK: - Entity Form Configuration

public struct EntityFormConfiguration {
    let entityType: EntityType
    let title: String
    let primaryButtonTitle: String
    let leadingButtonTitle: String
    let fields: [FormField]
    
    public enum EntityType {
        case athlete
        case team
        case skill
        case routine
        case stuntGroup
        case practiceSession
    }
    
    public struct FormField {
        let key: String
        let label: String
        let type: FieldType
        let isRequired: Bool
        let validation: ((Any) -> Bool)?
        let relationshipKey: String? // For handling relationships
        
        public enum FieldType {
            case text
            case number
            case picker([String])
            case date
            case boolean
            case multilineText
            case relationship(EntityType) // For Core Data relationships
            
            var isRelationship: Bool {
                switch self {
                case .relationship:
                    return true
                default:
                    return false
                }
            }
        }
        
        public init(key: String, label: String, type: FieldType, isRequired: Bool = false, validation: ((Any) -> Bool)? = nil, relationshipKey: String? = nil) {
            self.key = key
            self.label = label
            self.type = type
            self.isRequired = isRequired
            self.validation = validation
            self.relationshipKey = relationshipKey
        }
    }
}

// MARK: - Entity Form View Model

@MainActor
public class EntityFormViewModel<EntityType: NSManagedObject>: ObservableObject {
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var formData: [String: Any] = [:]
    
    private let context: NSManagedObjectContext
    private let configuration: EntityFormConfiguration
    private var existingEntity: EntityType?
    
    var canSubmit: Bool {
        guard !isLoading else { return false }
        return validateForm()
    }
    
    public init(configuration: EntityFormConfiguration, context: NSManagedObjectContext) {
        self.configuration = configuration
        self.context = context
    }
    
    func prepareForAdd() {
        existingEntity = nil
        formData = [:]
        errorMessage = nil
        isLoading = false
        
        // Set default values for required fields
        for field in configuration.fields where field.isRequired {
            switch field.type {
            case .text, .multilineText:
                formData[field.key] = ""
            case .number:
                formData[field.key] = 0
            case .picker(let options):
                formData[field.key] = options.first ?? ""
            case .date:
                formData[field.key] = Date()
            case .boolean:
                formData[field.key] = false
            case .relationship:
                // Relationships are handled separately
                break
            }
        }
    }
    
    func prepareForEdit(_ entity: EntityType) {
        existingEntity = entity
        formData = [:]
        errorMessage = nil
        isLoading = false
        
        // Populate form with existing entity data
        for field in configuration.fields {
            let value = entity.value(forKey: field.key)
            formData[field.key] = value ?? getDefaultValue(for: field.type)
        }
    }
    
    func save() async {
        guard validateForm() else {
            errorMessage = "Please fill in all required fields"
            return
        }
        
        isLoading = true
        errorMessage = nil
        
        do {
            if let existing = existingEntity {
                // Update existing entity
                for (key, value) in formData {
                    if let field = configuration.fields.first(where: { $0.key == key }),
                       field.type.isRelationship {
                        // Handle relationship fields
                        if let relationshipKey = field.relationshipKey {
                            existing.setValue(value, forKey: relationshipKey)
                        }
                    } else {
                        existing.setValue(value, forKey: key)
                    }
                }
            } else {
                // Create new entity
                let entity = EntityType(context: context)
                entity.setValue(UUID(), forKey: "id")
                entity.setValue(Date(), forKey: "createdDate")
                
                for (key, value) in formData {
                    if let field = configuration.fields.first(where: { $0.key == key }),
                       field.type.isRelationship {
                        // Handle relationship fields
                        if let relationshipKey = field.relationshipKey {
                            entity.setValue(value, forKey: relationshipKey)
                        }
                    } else {
                        entity.setValue(value, forKey: key)
                    }
                }
                
                // Set up relationships that are not in form data
                setupEntityRelationships(entity)
            }
            
            try context.save()
            resetForm()
        } catch {
            errorMessage = "Failed to save: \(error.localizedDescription)"
        }
        
        isLoading = false
    }
    
    func resetForm() {
        formData = [:]
        errorMessage = nil
        isLoading = false
        existingEntity = nil
    }
    
    func clearError() {
        errorMessage = nil
    }
    
    private func validateForm() -> Bool {
        for field in configuration.fields where field.isRequired {
            guard let value = formData[field.key] else { return false }
            
            switch field.type {
            case .text, .multilineText:
                guard let stringValue = value as? String,
                      !stringValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                    return false
                }
            case .number:
                guard value is Int || value is Double else { return false }
            case .picker:
                guard let stringValue = value as? String,
                      !stringValue.isEmpty else { return false }
            case .date:
                guard value is Date else { return false }
            case .boolean:
                guard value is Bool else { return false }
            case .relationship:
                // Relationships are handled separately
                break
            }
            
            // Run custom validation if provided
            if let validation = field.validation {
                guard validation(value) else { return false }
            }
        }
        
        return true
    }
    
    private func getDefaultValue(for type: EntityFormConfiguration.FormField.FieldType) -> Any {
        switch type {
        case .text, .multilineText:
            return ""
        case .number:
            return 0
        case .picker(let options):
            return options.first ?? ""
        case .date:
            return Date()
        case .boolean:
            return false
        case .relationship:
            return NSNull()
        }
    }
    
    private func setupEntityRelationships(_ entity: EntityType) {
        // This method can be overridden in specific implementations
        // to set up relationships based on the entity type and context
    }
}
