#!/bin/bash
#
# add-viewmodel.sh
# CheerCenter Skill: ViewModel + View + Tests Bundle
#
# Usage: ./add-viewmodel.sh <ViewModelName> <FeatureName>
# Example: ./add-viewmodel.sh VideoPlayer VideoAnalysis
#

set -e

if [ -z "$1" ] || [ -z "$2" ]; then
    echo "Error: ViewModel name and feature name required"
    echo "Usage: ./add-viewmodel.sh <ViewModelName> <FeatureName>"
    echo "Example: ./add-viewmodel.sh VideoPlayer VideoAnalysis"
    exit 1
fi

VIEWMODEL_NAME="$1"
VIEWMODEL_NAME_LOWER=$(echo "$VIEWMODEL_NAME" | awk '{print tolower(substr($0,1,1)) substr($0,2)}')
FEATURE_NAME="$2"
VIEWMODEL_DIR="CheerCenter/Features/${FEATURE_NAME}/ViewModels"
VIEW_DIR="CheerCenter/Features/${FEATURE_NAME}/Views"
TEST_DIR="CheerCenterTests/${FEATURE_NAME}Tests"
DATE=$(date +"%m/%d/%y")

# Ensure directories exist
mkdir -p "${VIEWMODEL_DIR}"
mkdir -p "${VIEW_DIR}"
mkdir -p "${TEST_DIR}"

# Create ViewModel file
cat > "${VIEWMODEL_DIR}/${VIEWMODEL_NAME}ViewModel.swift" << EOF
//
//  ${VIEWMODEL_NAME}ViewModel.swift
//  CheerCenter
//
//  Created by Ian Richardson on ${DATE}.
//

import Foundation
import Combine
import CoreData

/// ViewModel for ${VIEWMODEL_NAME}
@MainActor
class ${VIEWMODEL_NAME}ViewModel: BaseViewModel {

    // MARK: - Published Properties

    @Published var viewState = ViewState()

    // TODO: Add your published properties here
    // Example:
    // @Published var items: [Item] = []

    // MARK: - Private Properties

    private var cancellables = Set<AnyCancellable>()

    // TODO: Add your services here
    // Example:
    // private let service: SomeService

    // MARK: - Initialization

    init() {
        // TODO: Inject your services
        // self.service = service
    }

    // MARK: - Public Methods

    /// Loads initial data
    func loadData() async {
        await viewState.withLoading {
            // TODO: Implement data loading
            try await Task.sleep(nanoseconds: 1_000_000_000) // Placeholder
        }
    }

    /// Refreshes data
    func refresh() async {
        await loadData()
    }

    // TODO: Add your public methods here
}
EOF

# Create View file with TestConfig guards
cat > "${VIEW_DIR}/${VIEWMODEL_NAME}View.swift" << EOF
//
//  ${VIEWMODEL_NAME}View.swift
//  CheerCenter
//
//  Created by Ian Richardson on ${DATE}.
//

import SwiftUI
import CoreData

/// View for ${VIEWMODEL_NAME}
struct ${VIEWMODEL_NAME}View: View {

    // MARK: - Properties

    @StateObject private var viewModel: ${VIEWMODEL_NAME}ViewModel
    @Environment(\.teamManager) private var teamManager

    // MARK: - FetchRequest (with TestConfig guard)

    // Uncomment and modify if you need @FetchRequest
    // @FetchRequest private var items: FetchedResults<Item>

    // MARK: - Initialization

    init(viewModel: ${VIEWMODEL_NAME}ViewModel? = nil) {
        // TestConfig guard for FetchRequest
        // guard !TestConfig.isRunningTests else {
        //     self._items = FetchRequest(
        //         sortDescriptors: [],
        //         predicate: NSPredicate(value: false)
        //     )
        //     self._viewModel = StateObject(wrappedValue: viewModel ?? ${VIEWMODEL_NAME}ViewModel())
        //     return
        // }

        // Production FetchRequest setup
        // self._items = FetchRequest(
        //     sortDescriptors: [NSSortDescriptor(keyPath: \\Item.createdDate, ascending: false)],
        //     predicate: NSPredicate(format: "team == %@", teamManager.currentTeam ?? Team())
        // )

        self._viewModel = StateObject(wrappedValue: viewModel ?? ${VIEWMODEL_NAME}ViewModel())
    }

    // MARK: - Body

    var body: some View {
        NavigationView {
            ZStack {
                if viewState.isLoading {
                    loadingView
                } else {
                    contentView
                }
            }
            .navigationTitle("${VIEWMODEL_NAME}")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    refreshButton
                }
            }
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
        ScrollView {
            VStack(spacing: 16) {
                // TODO: Implement your content view
                Text("${VIEWMODEL_NAME} Content")
                    .font(.headline)

                // Example: List items from FetchRequest
                // ForEach(items) { item in
                //     ItemRow(item: item)
                // }
            }
            .padding()
        }
        .refreshable {
            await viewModel.refresh()
        }
    }

    private var loadingView: some View {
        VStack(spacing: 16) {
            ProgressView()
            Text("Loading...")
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
    }

    private var refreshButton: some View {
        Button {
            Task {
                await viewModel.refresh()
            }
        } label: {
            Image(systemName: "arrow.clockwise")
        }
        .disabled(viewState.isLoading)
    }

    // MARK: - Computed Properties

    private var viewState: ViewState {
        viewModel.viewState
    }
}

// MARK: - Preview

#Preview {
    ${VIEWMODEL_NAME}View()
}
EOF

# Create Test file
cat > "${TEST_DIR}/${VIEWMODEL_NAME}ViewModelTests.swift" << EOF
//
//  ${VIEWMODEL_NAME}ViewModelTests.swift
//  CheerCenterTests
//
//  Created by Ian Richardson on ${DATE}.
//

import XCTest
import CoreData
import Combine
@testable import CheerCenter

/// Tests for ${VIEWMODEL_NAME}ViewModel
@MainActor
final class ${VIEWMODEL_NAME}ViewModelTests: XCTestCase {

    // MARK: - Properties

    var sut: ${VIEWMODEL_NAME}ViewModel!
    var testContext: NSManagedObjectContext!
    var cancellables: Set<AnyCancellable>!

    // TODO: Add mock services
    // var mockService: MockService!

    // MARK: - Setup & Teardown

    override func setUp() async throws {
        try await super.setUp()
        testContext = SharedTestCoreDataStack.shared.context
        cancellables = Set<AnyCancellable>()

        // TODO: Initialize mock services
        // mockService = MockService(context: testContext)

        sut = ${VIEWMODEL_NAME}ViewModel()
    }

    override func tearDown() async throws {
        sut = nil
        cancellables = nil
        // mockService = nil
        SharedTestCoreDataStack.shared.clearAllData()
        testContext = nil
        try await super.tearDown()
    }

    // MARK: - Initialization Tests

    func test_Given${VIEWMODEL_NAME}ViewModel_WhenInitialized_ThenPropertiesAreSet() {
        // Given/When: ViewModel is initialized in setUp

        // Then
        XCTAssertNotNil(sut)
        XCTAssertFalse(sut.viewState.isLoading)
        XCTAssertNil(sut.viewState.error)
    }

    // MARK: - Load Data Tests

    func test_GivenViewModel_WhenLoadingData_ThenLoadingStateIsManaged() async {
        // Given
        var loadingStates: [Bool] = []
        sut.viewState.\$isLoading
            .sink { loadingStates.append(\$0) }
            .store(in: &cancellables)

        // When
        await sut.loadData()

        // Then
        // Should go from false → true → false
        XCTAssertTrue(loadingStates.contains(true), "Should have set loading to true")
        XCTAssertFalse(sut.viewState.isLoading, "Should have set loading back to false")
    }

    // MARK: - Refresh Tests

    func test_GivenViewModel_WhenRefreshing_ThenDataIsReloaded() async {
        // Given
        await sut.loadData()

        // When
        await sut.refresh()

        // Then
        XCTAssertFalse(sut.viewState.isLoading)
    }

    // MARK: - Error Handling Tests

    func test_GivenError_WhenLoadingFails_ThenErrorIsSet() async {
        // Given
        // TODO: Configure mock service to throw error
        // mockService.shouldThrowError = true

        // When
        await sut.loadData()

        // Then
        // TODO: Verify error handling
        // XCTAssertNotNil(sut.viewState.error)
        // XCTAssertTrue(sut.viewState.showingError)
    }

    // TODO: Add more tests for your specific functionality
}
EOF

echo "✅ ViewModel bundle created successfully!"
echo ""
echo "📋 Next steps:"
echo ""
echo "1. If needed, add lazy property to DependencyContainer.swift:"
echo "   lazy var ${VIEWMODEL_NAME_LOWER}ViewModel: ${VIEWMODEL_NAME}ViewModel = {"
echo "       ${VIEWMODEL_NAME}ViewModel()"
echo "   }()"
echo ""
echo "2. Implement ViewModel logic:"
echo "   - ${VIEWMODEL_DIR}/${VIEWMODEL_NAME}ViewModel.swift"
echo "     * Add @Published properties for state"
echo "     * Inject required services in init"
echo "     * Implement loadData() and other methods"
echo ""
echo "3. Implement View UI:"
echo "   - ${VIEW_DIR}/${VIEWMODEL_NAME}View.swift"
echo "     * Add @FetchRequest if needed (with TestConfig guard)"
echo "     * Build contentView with your UI components"
echo "     * Wire up actions to ViewModel methods"
echo ""
echo "4. Complete tests:"
echo "   - ${TEST_DIR}/${VIEWMODEL_NAME}ViewModelTests.swift"
echo "     * Add mock services if needed"
echo "     * Test all public methods"
echo "     * Test error scenarios"
echo ""
echo "5. Run tests:"
echo "   xcodebuild test -project CheerCenter.xcodeproj -scheme CheerCenter \\"
echo "     -only-testing:CheerCenterTests/${VIEWMODEL_NAME}ViewModelTests"
echo ""
echo "6. Run SwiftLint: swiftlint --fix"
echo ""
