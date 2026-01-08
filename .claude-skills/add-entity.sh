#!/bin/bash
#
# add-entity.sh
# CheerCenter Skill: Core Data Entity → Service → DI Pipeline
#
# Usage: ./add-entity.sh <EntityName> <FeatureName>
# Example: ./add-entity.sh Video VideoAnalysis
#

set -e

if [ -z "$1" ] || [ -z "$2" ]; then
    echo "Error: Entity name and feature name required"
    echo "Usage: ./add-entity.sh <EntityName> <FeatureName>"
    echo "Example: ./add-entity.sh Video VideoAnalysis"
    exit 1
fi

ENTITY_NAME="$1"
ENTITY_NAME_LOWER=$(echo "$ENTITY_NAME" | awk '{print tolower(substr($0,1,1)) substr($0,2)}')
FEATURE_NAME="$2"
SERVICE_DIR="CheerCenter/Features/${FEATURE_NAME}/Services"
MODEL_DIR="CheerCenter/Core/Data/Models"
TEST_DIR="CheerCenterTests/${FEATURE_NAME}Tests"
DATE=$(date +"%m/%d/%y")

# Ensure directories exist
mkdir -p "${SERVICE_DIR}"
mkdir -p "${MODEL_DIR}"
mkdir -p "${TEST_DIR}"

# Create Entity Model extension file (for custom properties/methods)
cat > "${MODEL_DIR}/${ENTITY_NAME}+Extensions.swift" << EOF
//
//  ${ENTITY_NAME}+Extensions.swift
//  CheerCenter
//
//  Created by Ian Richardson on ${DATE}.
//

import Foundation
import CoreData

extension ${ENTITY_NAME} {

    // MARK: - Convenience Properties

    /// Safely unwrapped ID
    var safeID: UUID {
        id ?? UUID()
    }

    // MARK: - Validation

    /// Validates the ${ENTITY_NAME} instance
    /// - Throws: ${ENTITY_NAME}Error if validation fails
    func validate() throws {
        // TODO: Add validation logic
    }

    // MARK: - Factory Methods

    /// Creates a new ${ENTITY_NAME} in the given context
    /// - Parameters:
    ///   - context: The NSManagedObjectContext to create the entity in
    /// - Returns: A new ${ENTITY_NAME} instance
    static func create(in context: NSManagedObjectContext) -> ${ENTITY_NAME} {
        let entity = ${ENTITY_NAME}(context: context)
        entity.id = UUID()
        entity.createdDate = Date()
        return entity
    }
}
EOF

# Create Service Protocol
cat > "${SERVICE_DIR}/${ENTITY_NAME}ServiceProtocol.swift" << EOF
//
//  ${ENTITY_NAME}ServiceProtocol.swift
//  CheerCenter
//
//  Created by Ian Richardson on ${DATE}.
//

import Foundation
import CoreData

/// Protocol defining ${ENTITY_NAME} service operations
@MainActor
protocol ${ENTITY_NAME}ServiceProtocol: CRUDServiceProtocol where Entity == ${ENTITY_NAME} {

    /// Fetch all ${ENTITY_NAME} entities
    /// - Returns: Array of ${ENTITY_NAME} instances
    /// - Throws: ${ENTITY_NAME}Error if fetch fails
    func fetchAll() async throws -> [${ENTITY_NAME}]

    /// Create a new ${ENTITY_NAME}
    /// - Returns: The created ${ENTITY_NAME}
    /// - Throws: ${ENTITY_NAME}Error if creation fails
    func create() async throws -> ${ENTITY_NAME}

    /// Update an existing ${ENTITY_NAME}
    /// - Parameter entity: The ${ENTITY_NAME} to update
    /// - Throws: ${ENTITY_NAME}Error if update fails
    func update(_ entity: ${ENTITY_NAME}) async throws

    /// Delete a ${ENTITY_NAME}
    /// - Parameter entity: The ${ENTITY_NAME} to delete
    /// - Throws: ${ENTITY_NAME}Error if deletion fails
    func delete(_ entity: ${ENTITY_NAME}) async throws
}
EOF

# Create Domain Error enum
cat > "${SERVICE_DIR}/${ENTITY_NAME}Error.swift" << EOF
//
//  ${ENTITY_NAME}Error.swift
//  CheerCenter
//
//  Created by Ian Richardson on ${DATE}.
//

import Foundation

/// Errors that can occur during ${ENTITY_NAME} operations
enum ${ENTITY_NAME}Error: LocalizedError {
    case notFound
    case invalidData
    case creationFailed
    case updateFailed
    case deletionFailed
    case validationFailed(String)

    var errorDescription: String? {
        switch self {
        case .notFound:
            return "${ENTITY_NAME} not found"
        case .invalidData:
            return "Invalid ${ENTITY_NAME} data"
        case .creationFailed:
            return "Failed to create ${ENTITY_NAME}"
        case .updateFailed:
            return "Failed to update ${ENTITY_NAME}"
        case .deletionFailed:
            return "Failed to delete ${ENTITY_NAME}"
        case .validationFailed(let message):
            return "Validation failed: \(message)"
        }
    }
}
EOF

# Create Service Implementation
cat > "${SERVICE_DIR}/${ENTITY_NAME}Service.swift" << EOF
//
//  ${ENTITY_NAME}Service.swift
//  CheerCenter
//
//  Created by Ian Richardson on ${DATE}.
//

import Foundation
import CoreData

/// Service for managing ${ENTITY_NAME} operations
@MainActor
class ${ENTITY_NAME}Service: BaseCoreDataService, ${ENTITY_NAME}ServiceProtocol {

    // MARK: - Type Alias

    typealias Entity = ${ENTITY_NAME}

    // MARK: - Properties

    static let shared = ${ENTITY_NAME}Service()

    // MARK: - Initialization

    override init(
        context: NSManagedObjectContext = PersistenceController.shared.container.viewContext
    ) {
        super.init(context: context)
    }

    // MARK: - ${ENTITY_NAME}ServiceProtocol Implementation

    func fetchAll() async throws -> [${ENTITY_NAME}] {
        let request = ${ENTITY_NAME}.fetchRequest()
        request.sortDescriptors = [NSSortDescriptor(keyPath: \\${ENTITY_NAME}.createdDate, ascending: false)]

        do {
            return try await fetch(request)
        } catch {
            throw ${ENTITY_NAME}Error.notFound
        }
    }

    func create() async throws -> ${ENTITY_NAME} {
        return try await performInBackgroundAndSave { [weak self] backgroundContext in
            guard let self = self else {
                throw ${ENTITY_NAME}Error.creationFailed
            }

            let entity = ${ENTITY_NAME}.create(in: backgroundContext)

            // TODO: Set additional properties

            try entity.validate()
            return entity
        }
    }

    func update(_ entity: ${ENTITY_NAME}) async throws {
        try await performInBackgroundAndSave { backgroundContext in
            guard let bgEntity = backgroundContext.object(with: entity.objectID) as? ${ENTITY_NAME} else {
                throw ${ENTITY_NAME}Error.updateFailed
            }

            // TODO: Update properties

            try bgEntity.validate()
        }
    }

    func delete(_ entity: ${ENTITY_NAME}) async throws {
        try await performInBackgroundAndSave { backgroundContext in
            guard let bgEntity = backgroundContext.object(with: entity.objectID) as? ${ENTITY_NAME} else {
                throw ${ENTITY_NAME}Error.deletionFailed
            }

            backgroundContext.delete(bgEntity)
        }
    }
}
EOF

# Create Test file
cat > "${TEST_DIR}/${ENTITY_NAME}ServiceTests.swift" << EOF
//
//  ${ENTITY_NAME}ServiceTests.swift
//  CheerCenterTests
//
//  Created by Ian Richardson on ${DATE}.
//

import XCTest
import CoreData
@testable import CheerCenter

/// Tests for ${ENTITY_NAME}Service
@MainActor
final class ${ENTITY_NAME}ServiceTests: XCTestCase {

    // MARK: - Properties

    var sut: ${ENTITY_NAME}Service!
    var testContext: NSManagedObjectContext!

    // MARK: - Setup & Teardown

    override func setUp() async throws {
        try await super.setUp()
        testContext = SharedTestCoreDataStack.shared.context
        sut = ${ENTITY_NAME}Service(context: testContext)
    }

    override func tearDown() async throws {
        sut = nil
        SharedTestCoreDataStack.shared.clearAllData()
        testContext = nil
        try await super.tearDown()
    }

    // MARK: - Creation Tests

    func test_Given${ENTITY_NAME}Service_WhenCreating_Then${ENTITY_NAME}IsCreated() async throws {
        // Given: Service is initialized in setUp

        // When
        let entity = try await sut.create()

        // Then
        XCTAssertNotNil(entity)
        XCTAssertNotNil(entity.id)
        XCTAssertNotNil(entity.createdDate)
    }

    // MARK: - Fetch Tests

    func test_Given${ENTITY_NAME}s_WhenFetchingAll_ThenAll${ENTITY_NAME}sReturned() async throws {
        // Given
        _ = try await sut.create()
        _ = try await sut.create()

        // When
        let entities = try await sut.fetchAll()

        // Then
        XCTAssertEqual(entities.count, 2)
    }

    // MARK: - Update Tests

    func test_Given${ENTITY_NAME}_WhenUpdating_Then${ENTITY_NAME}IsUpdated() async throws {
        // Given
        let entity = try await sut.create()

        // When
        // TODO: Update properties and call update
        try await sut.update(entity)

        // Then
        // TODO: Assert updated properties
        XCTAssertNotNil(entity)
    }

    // MARK: - Delete Tests

    func test_Given${ENTITY_NAME}_WhenDeleting_Then${ENTITY_NAME}IsDeleted() async throws {
        // Given
        let entity = try await sut.create()

        // When
        try await sut.delete(entity)

        // Then
        let entities = try await sut.fetchAll()
        XCTAssertEqual(entities.count, 0)
    }
}
EOF

echo "✅ Entity pipeline created successfully!"
echo ""
echo "📋 Next steps:"
echo ""
echo "1. Open CheerCenter.xcdatamodeld in Xcode and add the ${ENTITY_NAME} entity with:"
echo "   - id: UUID"
echo "   - createdDate: Date"
echo "   - (Add your custom attributes)"
echo ""
echo "2. Generate NSManagedObject subclass (or ensure it exists):"
echo "   - Editor → Create NSManagedObject Subclass"
echo "   - Select ${ENTITY_NAME} entity"
echo ""
echo "3. Add lazy properties to DependencyContainer.swift:"
echo "   lazy var ${ENTITY_NAME_LOWER}Service: ${ENTITY_NAME}Service = {"
echo "       ${ENTITY_NAME}Service(context: persistenceController.container.viewContext)"
echo "   }()"
echo ""
echo "4. Implement business logic in:"
echo "   - ${SERVICE_DIR}/${ENTITY_NAME}Service.swift"
echo "   - ${MODEL_DIR}/${ENTITY_NAME}+Extensions.swift"
echo ""
echo "5. Run tests:"
echo "   xcodebuild test -project CheerCenter.xcodeproj -scheme CheerCenter \\"
echo "     -only-testing:CheerCenterTests/${ENTITY_NAME}ServiceTests"
echo ""
echo "6. Run SwiftLint: swiftlint --fix"
echo ""
