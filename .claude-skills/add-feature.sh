#!/bin/bash
#
# add-feature.sh
# CheerCenter Skill: Complete Feature Scaffold
#
# Usage: ./add-feature.sh <FeatureName>
# Example: ./add-feature.sh VideoAnalysis
#

set -e

if [ -z "$1" ]; then
    echo "Error: Feature name required"
    echo "Usage: ./add-feature.sh <FeatureName>"
    exit 1
fi

FEATURE_NAME="$1"
FEATURE_NAME_LOWER=$(echo "$FEATURE_NAME" | awk '{print tolower(substr($0,1,1)) substr($0,2)}')
FEATURE_DIR="CheerCenter/Features/${FEATURE_NAME}"
DATE=$(date +"%m/%d/%y")

# Create directory structure
echo "📁 Creating feature directory structure..."
mkdir -p "${FEATURE_DIR}/Models"
mkdir -p "${FEATURE_DIR}/Services"
mkdir -p "${FEATURE_DIR}/ViewModels"
mkdir -p "${FEATURE_DIR}/Views"
mkdir -p "CheerCenterTests/${FEATURE_NAME}Tests"

# Create Models/.gitkeep
cat > "${FEATURE_DIR}/Models/.gitkeep" << 'EOF'
# Models directory for feature-specific models
# Remove this file once you add your first model
EOF

# Create base Service file
cat > "${FEATURE_DIR}/Services/${FEATURE_NAME}Service.swift" << EOF
//
//  ${FEATURE_NAME}Service.swift
//  CheerCenter
//
//  Created by Ian Richardson on ${DATE}.
//

import Foundation
import CoreData

/// Service for managing ${FEATURE_NAME} operations
@MainActor
class ${FEATURE_NAME}Service: BaseCoreDataService {

    // MARK: - Properties

    static let shared = ${FEATURE_NAME}Service()

    // MARK: - Initialization

    override init(
        context: NSManagedObjectContext = PersistenceController.shared.container.viewContext
    ) {
        super.init(context: context)
    }

    // MARK: - Public Methods

    // TODO: Add your service methods here
}
EOF

# Create base ViewModel file
cat > "${FEATURE_DIR}/ViewModels/${FEATURE_NAME}ViewModel.swift" << EOF
//
//  ${FEATURE_NAME}ViewModel.swift
//  CheerCenter
//
//  Created by Ian Richardson on ${DATE}.
//

import Foundation
import Combine

/// ViewModel for ${FEATURE_NAME} feature
@MainActor
class ${FEATURE_NAME}ViewModel: BaseViewModel {

    // MARK: - Published Properties

    @Published var viewState = ViewState()

    // MARK: - Private Properties

    private let service: ${FEATURE_NAME}Service
    private var cancellables = Set<AnyCancellable>()

    // MARK: - Initialization

    init(service: ${FEATURE_NAME}Service = .shared) {
        self.service = service
    }

    // MARK: - Public Methods

    func loadData() async {
        await viewState.withLoading {
            // TODO: Implement data loading
        }
    }
}
EOF

# Create base View file
cat > "${FEATURE_DIR}/Views/${FEATURE_NAME}View.swift" << EOF
//
//  ${FEATURE_NAME}View.swift
//  CheerCenter
//
//  Created by Ian Richardson on ${DATE}.
//

import SwiftUI

/// Main view for ${FEATURE_NAME} feature
struct ${FEATURE_NAME}View: View {

    // MARK: - Properties

    @StateObject private var viewModel: ${FEATURE_NAME}ViewModel

    // MARK: - Initialization

    init(viewModel: ${FEATURE_NAME}ViewModel = DependencyContainer.shared.${FEATURE_NAME_LOWER}ViewModel) {
        _viewModel = StateObject(wrappedValue: viewModel)
    }

    // MARK: - Body

    var body: some View {
        NavigationView {
            ZStack {
                if viewState.isLoading {
                    ProgressView("Loading...")
                } else {
                    contentView
                }
            }
            .navigationTitle("${FEATURE_NAME}")
            .alert("Error", isPresented: \$viewState.showingError) {
                Button("OK", role: .cancel) {}
            } message: {
                if let error = viewState.error {
                    Text(error.localizedDescription)
                }
            }
            .task {
                await viewModel.loadData()
            }
        }
    }

    // MARK: - Private Views

    private var contentView: some View {
        VStack {
            // TODO: Implement your view content
            Text("${FEATURE_NAME} View")
                .font(.headline)
        }
        .padding()
    }

    private var viewState: ViewState {
        viewModel.viewState
    }
}

// MARK: - Preview

#Preview {
    ${FEATURE_NAME}View()
}
EOF

# Create base Test file
cat > "CheerCenterTests/${FEATURE_NAME}Tests/${FEATURE_NAME}ViewModelTests.swift" << EOF
//
//  ${FEATURE_NAME}ViewModelTests.swift
//  CheerCenterTests
//
//  Created by Ian Richardson on ${DATE}.
//

import XCTest
import CoreData
@testable import CheerCenter

/// Tests for ${FEATURE_NAME}ViewModel
@MainActor
final class ${FEATURE_NAME}ViewModelTests: XCTestCase {

    // MARK: - Properties

    var sut: ${FEATURE_NAME}ViewModel!
    var mockService: ${FEATURE_NAME}Service!
    var testContext: NSManagedObjectContext!

    // MARK: - Setup & Teardown

    override func setUp() async throws {
        try await super.setUp()
        testContext = SharedTestCoreDataStack.shared.context
        mockService = ${FEATURE_NAME}Service(context: testContext)
        sut = ${FEATURE_NAME}ViewModel(service: mockService)
    }

    override func tearDown() async throws {
        sut = nil
        mockService = nil
        SharedTestCoreDataStack.shared.clearAllData()
        testContext = nil
        try await super.tearDown()
    }

    // MARK: - Tests

    func test_Given${FEATURE_NAME}ViewModel_WhenInitialized_ThenPropertiesAreSet() {
        // Given/When: ViewModel is initialized in setUp

        // Then
        XCTAssertNotNil(sut)
        XCTAssertFalse(sut.viewState.isLoading)
        XCTAssertNil(sut.viewState.error)
    }

    // TODO: Add more tests
}
EOF

echo "✅ Feature structure created successfully!"
echo ""
echo "📋 Next steps:"
echo "1. Add lazy property to DependencyContainer.swift:"
echo "   lazy var ${FEATURE_NAME_LOWER}ViewModel: ${FEATURE_NAME}ViewModel = {"
echo "       ${FEATURE_NAME}ViewModel(service: ${FEATURE_NAME_LOWER}Service)"
echo "   }()"
echo ""
echo "   lazy var ${FEATURE_NAME_LOWER}Service: ${FEATURE_NAME}Service = {"
echo "       ${FEATURE_NAME}Service(context: persistenceController.container.viewContext)"
echo "   }()"
echo ""
echo "2. Implement your feature logic in:"
echo "   - ${FEATURE_DIR}/Services/${FEATURE_NAME}Service.swift"
echo "   - ${FEATURE_DIR}/ViewModels/${FEATURE_NAME}ViewModel.swift"
echo "   - ${FEATURE_DIR}/Views/${FEATURE_NAME}View.swift"
echo ""
echo "3. Add tests in:"
echo "   - CheerCenterTests/${FEATURE_NAME}Tests/"
echo ""
echo "4. Run SwiftLint: swiftlint --fix"
echo ""
