# CheerCenter Style Guide

This document outlines the coding standards and style guidelines for the CheerCenter iOS application.

## Table of Contents

1. [General Principles](#general-principles)
2. [SwiftLint Configuration](#swiftlint-configuration)
3. [Naming Conventions](#naming-conventions)
4. [Code Organization](#code-organization)
5. [Documentation](#documentation)
6. [Color System](#color-system)
7. [Architecture Patterns](#architecture-patterns)
8. [Error Handling](#error-handling)
9. [Testing](#testing)
10. [Performance](#performance)

## General Principles

### 1. Clarity Over Cleverness
- Write code that is easy to understand and maintain
- Use descriptive names that explain intent
- Avoid overly complex solutions when simple ones suffice

### 2. Consistency
- Follow established patterns throughout the codebase
- Use consistent naming conventions
- Maintain consistent code formatting

### 3. Performance Awareness
- Consider performance implications of design decisions
- Use appropriate data structures and algorithms
- Profile and optimize critical paths

### 4. Testability
- Write testable code with clear dependencies
- Use dependency injection where appropriate
- Separate business logic from UI logic

## SwiftLint Configuration

### Installation
SwiftLint is installed via Homebrew and configured via `.swiftlint.yml`.

### Key Rules
- **Line Length**: 120 characters warning, 150 characters error
- **File Length**: 500 lines warning, 1000 lines error
- **Function Body Length**: 50 lines warning, 100 lines error
- **Cyclomatic Complexity**: 10 warning, 20 error
- **Type Body Length**: 300 lines warning, 500 lines error

### Custom Rules
- Enforce `@MainActor` only on UI-related classes
- Enforce consistent naming for ViewModels, Services, and Views
- Enforce `@Published` properties are in `@MainActor` classes

## Naming Conventions

### Classes and Structs
- Use PascalCase
- Be descriptive and avoid abbreviations
- Use nouns or noun phrases

```swift
// Good
class SkillManagementService { }
struct AthletePerformanceProfile { }

// Bad
class Svc { }
struct AP { }
```

### Functions and Methods
- Use camelCase
- Use verbs or verb phrases
- Be descriptive about what the function does

```swift
// Good
func calculateRoutineScore() { }
func loadAthleteData() { }

// Bad
func calc() { }
func load() { }
```

### Variables and Properties
- Use camelCase
- Be descriptive and avoid abbreviations
- Use nouns or noun phrases

```swift
// Good
var athleteCount: Int
var isDataLoaded: Bool

// Bad
var cnt: Int
var loaded: Bool
```

### Constants
- Use camelCase for local constants
- Use PascalCase for global constants
- Use descriptive names

```swift
// Good
let maxSkillCount = 10
let DefaultCacheDuration: TimeInterval = 30.0

// Bad
let max = 10
let DEFAULT_CACHE = 30.0
```

### Enums
- Use PascalCase for enum names
- Use camelCase for case names
- Use descriptive names

```swift
// Good
enum SkillLevel {
    case beginner
    case intermediate
    case advanced
}

// Bad
enum Level {
    case b
    case i
    case a
}
```

## Code Organization

### File Structure
```
CheerCenter/
├── Models/           # Data models and entities
├── Views/            # SwiftUI views
├── ViewModels/       # ViewModels and business logic
├── Services/         # Service layer and data access
├── Utils/            # Utilities and helpers
├── Data/             # Core Data and data processing
└── Assets.xcassets/  # Images and colors
```

### Class Organization
1. **Properties** (public, then private)
2. **Initializers**
3. **Public Methods**
4. **Private Methods**
5. **Extensions**

### Method Organization
1. **Validation**
2. **Business Logic**
3. **Data Access**
4. **Error Handling**

## Documentation

### File Headers
Every Swift file should have a header:

```swift
//
//  FileName.swift
//  CheerCenter
//
//  Created by Ian Richardson on 9/5/25.
//
```

### Class Documentation
Use triple-slash comments for public classes:

```swift
/// Service for comprehensive skill management including assignment, organization, and tracking.
/// Handles skill creation, section management, athlete assignments, and performance tracking
/// with flexible section-based organization instead of rigid Section entities.
class SkillManagementService: BaseCoreDataService {
```

### Method Documentation
Document public methods with parameters and return values:

```swift
/// Add a skill to a routine with section metadata
/// - Parameters:
///   - routine: The routine to add the skill to
///   - name: The name of the skill
///   - difficulty: The difficulty level of the skill
///   - sectionName: The name of the section
/// - Returns: The created skill, or nil if creation failed
func addSkill(to routine: Routine, name: String, difficulty: String, sectionName: String) -> Skill? {
```

## Color System

### Centralized Colors
All colors are defined in `AppColors.swift` for consistency:

```swift
// Use semantic color names
AppColors.primary
AppColors.success
AppColors.error

// Use helper methods for dynamic colors
AppColors.color(for: 5) // Level 5 color
AppColors.color(for: "stunt") // Stunt section color
```

### Color Naming
- Use semantic names (e.g., `success`, `error`, `warning`)
- Use descriptive names (e.g., `level1`, `level2`, `level3`)
- Use consistent naming patterns

### Color Usage
- Always use `AppColors` instead of hardcoded colors
- Use semantic colors for UI states
- Use brand colors for consistent theming

## Architecture Patterns

### MVVM Pattern
- **Models**: Data structures and business entities
- **Views**: SwiftUI views and UI components
- **ViewModels**: Business logic and state management

### Service Layer
- **Services**: Handle data access and business logic
- **Repositories**: Abstract data access
- **Managers**: Coordinate between services

### Dependency Injection
- Use constructor injection for dependencies
- Avoid singleton pattern where possible
- Use protocols for testability

## Error Handling

### Error Types
- Use specific error types for different scenarios
- Provide meaningful error messages
- Include context information

```swift
enum SkillError: LocalizedError {
    case invalidName
    case duplicateSkill
    case invalidDifficulty
    
    var errorDescription: String? {
        switch self {
        case .invalidName:
            return "Skill name cannot be empty"
        case .duplicateSkill:
            return "Skill already exists"
        case .invalidDifficulty:
            return "Invalid difficulty level"
        }
    }
}
```

### Error Handling Patterns
- Use `Result` type for operations that can fail
- Use `throws` for functions that can throw errors
- Handle errors gracefully in UI

## Testing

### Test Organization
- Mirror the source code structure
- Use descriptive test names
- Group related tests in classes

### Test Naming
- Use descriptive names that explain what is being tested
- Use the format: `test_GivenCondition_WhenAction_ThenExpectedResult`

```swift
func test_GivenValidSkillData_WhenAddingSkill_ThenSkillIsCreated() {
    // Test implementation
}
```

### Test Coverage
- Aim for high test coverage on business logic
- Focus on critical paths and edge cases
- Test error conditions and edge cases

## Performance

### Memory Management
- Use weak references to avoid retain cycles
- Use `@StateObject` and `@ObservedObject` appropriately
- Avoid unnecessary object creation

### Threading
- Use `@MainActor` only for UI-related classes
- Perform heavy operations on background threads
- Use `Task` for async operations

### Core Data
- Use background contexts for heavy operations
- Batch operations when possible
- Use appropriate fetch request configurations

## Code Review Checklist

### Before Submitting
- [ ] Code follows naming conventions
- [ ] Code is properly documented
- [ ] Code passes SwiftLint checks
- [ ] Code is properly tested
- [ ] Code follows architecture patterns
- [ ] Code handles errors appropriately
- [ ] Code is performant
- [ ] Code is readable and maintainable

### Review Focus Areas
- **Correctness**: Does the code work as intended?
- **Readability**: Is the code easy to understand?
- **Maintainability**: Is the code easy to modify?
- **Performance**: Is the code efficient?
- **Security**: Are there any security concerns?
- **Testing**: Is the code properly tested?

## Tools and Resources

### Development Tools
- **Xcode**: Primary IDE
- **SwiftLint**: Code style enforcement
- **SwiftFormat**: Code formatting (optional)
- **Instruments**: Performance profiling

### Documentation
- [Swift API Design Guidelines](https://swift.org/documentation/api-design-guidelines/)
- [SwiftLint Rules](https://realm.github.io/SwiftLint/rule-directory.html)
- [SwiftUI Documentation](https://developer.apple.com/documentation/swiftui/)

### Code Quality
- Regular code reviews
- Automated testing
- Continuous integration
- Performance monitoring

## Conclusion

This style guide should be followed by all developers working on the CheerCenter project. It provides a foundation for consistent, maintainable, and high-quality code. Regular updates to this guide are encouraged as the project evolves and new patterns emerge.

For questions or suggestions about this style guide, please discuss with the development team.
