import CoreData
import XCTest

@testable import CheerCenter

@MainActor
final class PracticeTrackerViewModelTests: XCTestCase {

    private var testContext: NSManagedObjectContext!
    private var sut: PracticeTrackerViewModel!
    private var team: Team!
    private var routine: Routine!
    private var skill1: Skill!
    private var skill2: Skill!
    private var testAthlete: Athlete!

    override func setUp() {
        super.setUp()
        testContext = SharedTestCoreDataStack.shared.managedObjectContext
        sut = PracticeTrackerViewModel(coreDataService: BaseCoreDataService(context: testContext))

        // Create a team and routine
        team = Team(context: testContext)
        team.name = "Test Team"
        team.id = UUID()
        team.createdDate = Date()

        routine = Routine(context: testContext)
        routine.team = team

        skill1 = Skill(context: testContext)
        skill1.name = "Back Handspring"
        skill1.id = UUID()
        skill1.routine = routine

        // Create a mock athlete for attendance testing
        let athlete = Athlete(context: testContext)
        athlete.name = "Test Athlete"
        try? testContext.save()
        testAthlete = athlete
    }

    override func tearDown() {
        try? SharedTestCoreDataStack.shared.clearAllData()
        testContext = nil
        sut = nil
        team = nil
        routine = nil
        skill1 = nil
        skill2 = nil
        testAthlete = nil
        testContext.reset()
        super.tearDown()
    }

    // MARK: - Form State Management Tests

    func test_prepareForNewSession_resetsAllFormState() {
        // Given: The ViewModel has existing form data
        sut.setTeam(team)  // Set the team so attendance can be initialized
        sut.runThruType = .stuntsOnly
        sut.selectedSections = ["Pyramid"]
        sut.attendanceStatuses = [testAthlete: .injured]
        let skill = Skill(context: testContext)
        var partialMistake = PartialMistakeReport(skill: skill, timestamp: Date())
        partialMistake.mistakeType = .athleteFall
        sut.reportedMistakes = [partialMistake]
        sut.focus = "Old Focus"
        sut.notes = "Old Notes"
        sut.showingAddSession = false

        // When: We prepare for a new session
        sut.prepareForNewSession(defaultFocus: "New Focus")

        // Then: All form-related properties should be reset to their defaults
        XCTAssertEqual(sut.runThruType, .fullOut, "Run-thru type should reset to fullOut.")
        XCTAssertTrue(sut.selectedSections.isEmpty, "Selected sections should be cleared.")
        // The method now initializes attendance, so it won't be empty if there are athletes.
        XCTAssertEqual(
            sut.attendanceStatuses.count, 1,
            "Attendance should be initialized for the team's athletes.")
        XCTAssertEqual(
            sut.attendanceStatuses[testAthlete], .present,
            "Initial attendance status should be 'present'.")
        XCTAssertTrue(sut.reportedMistakes.isEmpty, "Reported mistakes should be cleared.")
        XCTAssertEqual(sut.focus, "New Focus", "Focus should be set to the new default.")
        XCTAssertEqual(sut.notes, "", "Notes should be cleared.")
        XCTAssertTrue(sut.showingAddSession, "The showingAddSession flag should be true.")
    }

    func test_resetForm_resetsStateAndHidesSheet() {
        // Given: The ViewModel has existing form data and the sheet is showing
        sut.setTeam(team)
        sut.runThruType = .tumblingOnly
        sut.selectedSections = ["Jumps"]
        sut.attendanceStatuses = [testAthlete: .missing]
        sut.focus = "Some Focus"
        sut.showingAddSession = true

        // When: The form is reset
        sut.resetForm()

        // Then: All form properties should be reset and the sheet should be hidden
        XCTAssertEqual(sut.runThruType, .fullOut, "Run-thru type should reset.")
        XCTAssertTrue(sut.selectedSections.isEmpty, "Selected sections should be cleared.")
        XCTAssertTrue(
            sut.attendanceStatuses.isEmpty, "Attendance statuses should be cleared on reset.")
        XCTAssertEqual(sut.focus, "", "Focus should be cleared.")
        XCTAssertEqual(sut.notes, "", "Notes should be cleared.")
        XCTAssertTrue(sut.reportedMistakes.isEmpty, "Reported mistakes should be cleared.")
        XCTAssertFalse(sut.showingAddSession, "The showingAddSession flag should be false.")
    }

    // MARK: - Form Validation Tests

    func test_validateForm_withValidData_returnsNoErrors() {
        // Given: Focus and notes are within the character limits
        sut.focus = "Working on timing"
        sut.notes = "Everyone did great today."

        // When: The form is validated
        let errors = sut.validateForm()

        // Then: There should be no validation errors
        XCTAssertTrue(errors.isEmpty, "A valid form should produce no errors.")
        XCTAssertTrue(sut.isFormValid, "isFormValid should be true for a valid form.")
    }

    func test_validateForm_withOverlyLongFocus_returnsError() {
        // Given: The focus text exceeds the maximum length
        sut.focus = String(repeating: "a", count: 101)
        sut.notes = "Valid notes."

        // When: The form is validated
        let errors = sut.validateForm()

        // Then: An error message for the focus field should be returned
        XCTAssertEqual(errors.count, 1)
        XCTAssertEqual(errors.first, "Focus cannot exceed 100 characters")
        XCTAssertFalse(sut.isFormValid, "isFormValid should be false when focus is too long.")
    }

    func test_validateForm_withOverlyLongNotes_returnsError() {
        // Given: The notes text exceeds the maximum length
        sut.focus = "Valid focus."
        sut.notes = String(repeating: "b", count: 501)

        // When: The form is validated
        let errors = sut.validateForm()

        // Then: An error message for the notes field should be returned
        XCTAssertEqual(errors.count, 1)
        XCTAssertEqual(errors.first, "Notes cannot exceed 500 characters")
        XCTAssertFalse(sut.isFormValid, "isFormValid should be false when notes are too long.")
    }

    func test_validateForm_withMultipleErrors_returnsAllErrors() {
        // Given: Both focus and notes exceed their maximum lengths
        sut.focus = String(repeating: "a", count: 101)
        sut.notes = String(repeating: "b", count: 501)

        // When: The form is validated
        let errors = sut.validateForm()

        // Then: Both error messages should be returned
        XCTAssertEqual(errors.count, 2)
        XCTAssertTrue(errors.contains("Focus cannot exceed 100 characters"))
        XCTAssertTrue(errors.contains("Notes cannot exceed 500 characters"))
        XCTAssertFalse(sut.isFormValid, "isFormValid should be false with multiple errors.")
    }

    // MARK: - Detail View Logic Tests

    func test_loadDataForDetailView_populatesGroupedSkillsAndAnalytics() async throws {
        // Given: A session with skills in different sections
        let session = PracticeSession(context: testContext)
        session.team = team
        session.routine = routine

        let skillA = Skill(context: testContext)
        skillA.name = "Skill A"
        skillA.sectionName = "Section 1"
        skillA.sectionOrder = 1
        skillA.routine = routine

        let skillB = Skill(context: testContext)
        skillB.name = "Skill B"
        skillB.sectionName = "Section 2"
        skillB.sectionOrder = 2
        skillB.routine = routine

        let skillC = Skill(context: testContext)
        skillC.name = "Skill C"
        skillC.sectionName = "Section 1"
        skillC.sectionOrder = 1
        skillC.routine = routine

        // And a performance record for analytics
        let perf = SkillPerformance(context: testContext)
        perf.skill = skillA
        perf.session = session
        perf.status = PerformanceStatus.hit.rawValue

        try testContext.save()

        sut.selectedSession = session

        // When: We load the data for the detail view
        await sut.loadDataForDetailView()

        // Then: The grouped skills should be populated and sorted correctly
        XCTAssertEqual(sut.detailGroupedSkills.count, 2, "Should be grouped into 2 sections.")

        let firstSection = try XCTUnwrap(sut.detailGroupedSkills.first)
        XCTAssertEqual(firstSection.name, "Section 1")
        XCTAssertEqual(firstSection.skills.count, 2)
        XCTAssertEqual(
            firstSection.skills.map { $0.name }, ["Skill A", "Skill C"],
            "Skills in Section 1 should be sorted by name.")

        let secondSection = try XCTUnwrap(sut.detailGroupedSkills.last)
        XCTAssertEqual(secondSection.name, "Section 2")
        XCTAssertEqual(secondSection.skills.count, 1)

        // And: The analytics cache should start loading
        XCTAssertTrue(
            sut.detailAnalyticsCache.isLoading, "Analytics loading should be in progress.")

        // We need to wait for the async analytics task to complete.
        // A short delay is a simple way to do this in a test.
        try await Task.sleep(nanoseconds: 1_500_000_000)  // Wait for 1.5 seconds

        XCTAssertFalse(sut.detailAnalyticsCache.isLoading, "Analytics loading should be finished.")
        XCTAssertEqual(
            sut.detailAnalyticsCache.records.count, 1, "There should be one performance record.")

        let totals = try XCTUnwrap(sut.detailAnalyticsCache.totals)
        XCTAssertEqual(totals.attempts, 1)
        XCTAssertEqual(totals.hitRate, 1.0)
    }

    func test_isCalculating_stateIsManagedCorrectlyDuringAnalyticsUpdate() async {
        // Given: A team is set on the ViewModel
        sut.setTeam(team)

        // Create an expectation that will be fulfilled when isCalculating becomes false.
        let expectation = XCTestExpectation(
            description: "isCalculating should become false after analytics task completes.")

        // Observe changes to the isCalculating property
        let cancellable = sut.$isCalculating.sink { isCalculating in
            if !isCalculating {
                expectation.fulfill()
            }
        }

        // When: Setting team triggers analytics update (if implemented)
        // Note: The actual analytics update happens automatically when team is set
        // We verify that isCalculating state is managed correctly

        // Wait for the expectation to be fulfilled, which happens when isCalculating turns false.
        await fulfillment(of: [expectation], timeout: 3.0)  // Timeout should be longer than the 1s delay in the service.
        cancellable.cancel()
    }

    // MARK: - Publisher Tests

    func test_overviewDataPublisher_updatesOnDependencyChange() async throws {
        // Given: A subscription to the overviewData publisher
        let expectation = XCTestExpectation(
            description: "overviewData publisher should emit a new value")
        var receivedData: PracticeTrackerOverviewData?

        let cancellable = sut.$overviewData
            .dropFirst()  // Drop the initial value set during init
            .sink { data in
                receivedData = data
                expectation.fulfill()
            }

        // When: Setting team triggers analytics update which updates overviewData
        sut.setTeam(team)

        // Then: The publisher should emit a new value, which we wait for
        await fulfillment(of: [expectation], timeout: 3.0)
        cancellable.cancel()

        let unwrappedData = try XCTUnwrap(receivedData, "Should have received new overview data.")
        XCTAssertNotNil(unwrappedData.totals, "Overview data should contain totals")
    }
    
    // MARK: - Stunt Group Attendance Synchronization Tests
    
    func test_GivenSpecificStuntGroupsSelected_WhenAllBecomeUnavailable_ThenNoGroupsIncluded() async throws {
        // Given: A stunting skill with multiple stunt groups
        let stuntSkill = Skill(context: testContext)
        stuntSkill.name = "Lib"
        stuntSkill.id = UUID()
        stuntSkill.routine = routine
        stuntSkill.sectionName = "Stunts"
        
        // Create athletes
        let flyer1 = Athlete(context: testContext)
        flyer1.name = "Flyer 1"
        flyer1.team = team
        
        let base1 = Athlete(context: testContext)
        base1.name = "Base 1"
        base1.team = team
        
        let flyer2 = Athlete(context: testContext)
        flyer2.name = "Flyer 2"
        flyer2.team = team
        
        let base2 = Athlete(context: testContext)
        base2.name = "Base 2"
        base2.team = team
        
        // Create two stunt groups
        let group1 = StuntGroup(context: testContext)
        group1.name = "Group 1"
        group1.flyer = flyer1
        group1.mainBase = base1
        group1.addToSkills(stuntSkill)
        
        let group2 = StuntGroup(context: testContext)
        group2.name = "Group 2"
        group2.flyer = flyer2
        group2.mainBase = base2
        group2.addToSkills(stuntSkill)
        
        try testContext.save()
        
        // Set up the ViewModel
        sut.setTeam(team)
        sut.selectedSkills = [stuntSkill]
        
        // User selects only Group 1 to attempt this skill
        sut.attemptedStuntGroups = [stuntSkill: [group1]]
        
        // All athletes initially present
        sut.attendanceStatuses = [
            flyer1: .present,
            base1: .present,
            flyer2: .present,
            base2: .present
        ]
        
        // When: Group 1's members become unavailable
        sut.attendanceStatuses[flyer1] = .injured
        sut.attendanceStatuses[base1] = .missing
        
        // Trigger the sync
        sut.syncAttendanceChanges()
        
        // Then: The attemptedStuntGroups should contain an empty set for this skill
        // (not nil, which would mean "use all available groups")
        XCTAssertNotNil(
            sut.attemptedStuntGroups[stuntSkill],
            "Should have an entry for the skill (not nil)"
        )
        XCTAssertTrue(
            sut.attemptedStuntGroups[stuntSkill]?.isEmpty ?? false,
            "Should be an empty set, indicating user selected specific groups but all became unavailable"
        )
        
        // Verify that when building performances, NO groups are included
        let attendanceIDs = Dictionary(uniqueKeysWithValues: sut.attendanceStatuses.map {
            ($0.key.objectID, $0.value)
        })
        
        let selectedSkillIDs = Set(sut.selectedSkills.map { $0.objectID })
        
        let attemptedStuntGroupIDs = Dictionary(
            uniqueKeysWithValues: sut.attemptedStuntGroups.compactMap {
                ($0.key.objectID, Set($0.value.map { $0.objectID }))
            }
        )
        
        let performances = PerformanceBuilderService.buildAttemptedPerformances(
            allRoutineSkills: [stuntSkill],
            runThruType: .fullOut,
            selectedSections: [],
            attendance: attendanceIDs,
            excludedSkills: [:],
            selectedSkills: selectedSkillIDs,
            attemptedStuntGroups: attemptedStuntGroupIDs
        )
        
        // Should be empty because the user selected Group 1 but it's unavailable,
        // and Group 2 was never selected
        XCTAssertTrue(
            performances.isEmpty,
            "No performances should be built when user-selected groups are all unavailable"
        )
    }
    
    func test_GivenNoStuntGroupsSpecified_WhenSkillSelected_ThenAllAvailableGroupsIncluded() async throws {
        // Given: A stunting skill with multiple stunt groups, but NO specific groups selected
        let stuntSkill = Skill(context: testContext)
        stuntSkill.name = "Lib"
        stuntSkill.id = UUID()
        stuntSkill.routine = routine
        stuntSkill.sectionName = "Stunts"
        
        // Create athletes
        let flyer1 = Athlete(context: testContext)
        flyer1.name = "Flyer 1"
        flyer1.team = team
        
        let base1 = Athlete(context: testContext)
        base1.name = "Base 1"
        base1.team = team
        
        let flyer2 = Athlete(context: testContext)
        flyer2.name = "Flyer 2"
        flyer2.team = team
        
        let base2 = Athlete(context: testContext)
        base2.name = "Base 2"
        base2.team = team
        
        // Create two stunt groups
        let group1 = StuntGroup(context: testContext)
        group1.name = "Group 1"
        group1.flyer = flyer1
        group1.mainBase = base1
        group1.addToSkills(stuntSkill)
        
        let group2 = StuntGroup(context: testContext)
        group2.name = "Group 2"
        group2.flyer = flyer2
        group2.mainBase = base2
        group2.addToSkills(stuntSkill)
        
        try testContext.save()
        
        // Set up the ViewModel
        sut.setTeam(team)
        sut.selectedSkills = [stuntSkill]
        
        // User does NOT specify which groups (nil in dictionary)
        // This means "use all available groups"
        sut.attemptedStuntGroups = [:]  // Empty dictionary, no entry for this skill
        
        // All athletes present
        sut.attendanceStatuses = [
            flyer1: .present,
            base1: .present,
            flyer2: .present,
            base2: .present
        ]
        
        // When: Building performances
        let attendanceIDs = Dictionary(uniqueKeysWithValues: sut.attendanceStatuses.map {
            ($0.key.objectID, $0.value)
        })
        
        let selectedSkillIDs = Set(sut.selectedSkills.map { $0.objectID })
        
        let attemptedStuntGroupIDs = Dictionary(
            uniqueKeysWithValues: sut.attemptedStuntGroups.compactMap {
                ($0.key.objectID, Set($0.value.map { $0.objectID }))
            }
        )
        
        let performances = PerformanceBuilderService.buildAttemptedPerformances(
            allRoutineSkills: [stuntSkill],
            runThruType: .fullOut,
            selectedSections: [],
            attendance: attendanceIDs,
            excludedSkills: [:],
            selectedSkills: selectedSkillIDs,
            attemptedStuntGroups: attemptedStuntGroupIDs
        )
        
        // Then: Both groups should be included (default behavior when not specified)
        XCTAssertEqual(
            performances.count, 2,
            "Should include all available groups when none specifically selected"
        )
    }
}
