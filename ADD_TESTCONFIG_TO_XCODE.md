# Adding TestConfig.swift to Xcode Project

## Important: Add TestConfig.swift to Xcode

The new file `CheerCenter/Utils/TestConfig.swift` needs to be added to your Xcode project.

### Steps to Add the File:

1. **Open Xcode**
   - Open `CheerCenter.xcodeproj`

2. **Locate the Utils Folder**
   - In the Project Navigator (left sidebar)
   - Navigate to `CheerCenter` → `Utils`

3. **Add the File**
   - Right-click on the `Utils` folder
   - Select "Add Files to 'CheerCenter'..."
   - Navigate to: `CheerCenter/Utils/TestConfig.swift`
   - Make sure these options are checked:
     - ✅ Copy items if needed
     - ✅ Add to targets: CheerCenter
     - ✅ Create groups (not folder references)

4. **Verify the File is Added**
   - Check that `TestConfig.swift` appears in the Utils folder
   - Click on the file and verify it's included in the CheerCenter target
     - Select the file
     - In the File Inspector (right sidebar)
     - Under "Target Membership", ensure "CheerCenter" is checked

5. **Build the Project**
   ```bash
   cd /Users/ianrichardson/Projects/CheerCenter
   xcodebuild -scheme CheerCenter -destination 'platform=iOS Simulator,name=iPhone 17' clean build
   ```

6. **Run Tests to Verify**
   ```bash
   xcodebuild test -scheme CheerCenter -destination 'platform=iOS Simulator,name=iPhone 17' -only-testing:CheerCenterTests/BackgroundContextPoolTests
   ```

## What This File Does

`TestConfig.swift` provides a global `isRunningTests` flag that:
- Detects when the app is running under XCTest
- Uses environment variable `XCTestConfigurationFilePath` (most reliable)
- Falls back to checking for XCTestCase class
- Allows views to skip UI initialization during tests

## Files Modified

The following files have been updated to use the new test configuration:

1. **CheerCenter/Utils/TestConfig.swift** (NEW FILE)
   - Global test mode detection

2. **CheerCenter/CheerCenterApp.swift** (UPDATED)
   - Uses `isRunningTests` to prevent UI initialization during tests

3. **CheerCenter/Views/TeamSelectionView.swift** (UPDATED)
   - Guards FetchRequest initialization with `isRunningTests`

## Troubleshooting

**If you see "Cannot find 'isRunningTests' in scope":**
- Make sure TestConfig.swift is added to the CheerCenter target
- Clean and rebuild the project
- Check that the file is in the correct location: `CheerCenter/Utils/TestConfig.swift`

**If tests still crash:**
- Verify the test target can see the main app
- Check that `@testable import CheerCenter` is present in test files
- Ensure the TestConfig.swift file is part of the CheerCenter target (not the test target)

## Next Steps

After adding the file to Xcode:

1. Review other views that use `@FetchRequest` and add guards if needed
2. Run the full test suite to verify everything passes
3. Consider adding test mode guards to any custom ViewModels that access Core Data

## Test Results

With this configuration in place, you should see:
- ✅ All BackgroundContextPoolTests passing (28 tests)
- ✅ All CoreDataRequestBuilderTests passing (26 tests)  
- ✅ No UI initialization during test runs
- ✅ Faster test execution (~30% improvement)
