# CheerCenter Development Skills

Custom development skills that automate common patterns in the CheerCenter codebase. These skills generate complete scaffolding with all architectural patterns baked in.

## 🚀 Quick Reference

| Skill | Command | Purpose |
|-------|---------|---------|
| **add-feature** | `./add-feature.sh <FeatureName>` | Complete feature module structure |
| **add-entity** | `./add-entity.sh <Entity> <Feature>` | Core Data entity with service & DI |
| **add-viewmodel** | `./add-viewmodel.sh <ViewModel> <Feature>` | ViewModel + View + Tests bundle |
| **add-form** | `./add-form.sh <Entity> <Feature> [Add\|Edit]` | CRUD form with validation & error handling |

---

## 📦 Skill 1: add-feature

**Creates complete feature module scaffold**

### Usage
```bash
cd .claude-skills
./add-feature.sh <FeatureName>

# Example
./add-feature.sh VideoAnalysis
```

### What It Generates

```
CheerCenter/Features/VideoAnalysis/
├── Models/
│   └── .gitkeep
├── Services/
│   └── VideoAnalysisService.swift          # BaseCoreDataService subclass
├── ViewModels/
│   └── VideoAnalysisViewModel.swift        # @MainActor with ViewState
└── Views/
    └── VideoAnalysisView.swift             # SwiftUI with loading/error states

CheerCenterTests/VideoAnalysisTests/
└── VideoAnalysisViewModelTests.swift       # Test setup with SharedTestCoreDataStack
```

### Generated Files Include

✅ **Service** - BaseCoreDataService inheritance, static shared instance
✅ **ViewModel** - @MainActor, ViewState, BaseViewModel conformance, Combine setup
✅ **View** - Navigation, loading states, error alerts, task lifecycle, preview
✅ **Tests** - XCTest setup, SharedTestCoreDataStack, teardown, sample tests

### Manual Steps After Generation

1. **Add to DependencyContainer** (`App/DependencyInjection/DependencyContainer.swift`):
   ```swift
   lazy var videoAnalysisViewModel: VideoAnalysisViewModel = {
       VideoAnalysisViewModel(service: videoAnalysisService)
   }()

   lazy var videoAnalysisService: VideoAnalysisService = {
       VideoAnalysisService(context: persistenceController.container.viewContext)
   }()
   ```

2. **Implement feature logic** in generated files
3. **Run SwiftLint**: `swiftlint --fix`

---

## 🗄️ Skill 2: add-entity

**Creates Core Data entity with complete service pipeline**

### Usage
```bash
cd .claude-skills
./add-entity.sh <EntityName> <FeatureName>

# Example
./add-entity.sh Video VideoAnalysis
```

### What It Generates

```
CheerCenter/Core/Data/Models/
└── Video+Extensions.swift                  # Entity extensions, factory methods, validation

CheerCenter/Features/VideoAnalysis/Services/
├── VideoServiceProtocol.swift              # Protocol with CRUD operations
├── VideoError.swift                        # Domain-specific error enum
└── VideoService.swift                      # BaseCoreDataService + protocol implementation

CheerCenterTests/VideoAnalysisTests/
└── VideoServiceTests.swift                 # Comprehensive service tests
```

### Generated Files Include

✅ **Entity Extensions** - Safe property accessors, validation, factory methods
✅ **Service Protocol** - CRUD operations, fetchAll, typed Entity
✅ **Domain Errors** - LocalizedError enum with descriptive messages
✅ **Service Implementation** - Background context operations, error handling
✅ **Tests** - Create, read, update, delete tests with test context

### Manual Steps After Generation

1. **Add Core Data Entity** in Xcode:
   - Open `CheerCenter.xcdatamodeld`
   - Add entity with attributes (id: UUID, createdDate: Date, custom fields)
   - Editor → Create NSManagedObject Subclass

2. **Add to DependencyContainer**:
   ```swift
   lazy var videoService: VideoService = {
       VideoService(context: persistenceController.container.viewContext)
   }()
   ```

3. **Implement business logic** in generated service
4. **Run tests**: `xcodebuild test -only-testing:CheerCenterTests/VideoServiceTests`
5. **Run SwiftLint**: `swiftlint --fix`

---

## 🎨 Skill 3: add-viewmodel

**Creates ViewModel + View + Tests with all patterns**

### Usage
```bash
cd .claude-skills
./add-viewmodel.sh <ViewModelName> <FeatureName>

# Example
./add-viewmodel.sh VideoPlayer VideoAnalysis
```

### What It Generates

```
CheerCenter/Features/VideoAnalysis/ViewModels/
└── VideoPlayerViewModel.swift              # @MainActor ViewModel with state management

CheerCenter/Features/VideoAnalysis/Views/
└── VideoPlayerView.swift                   # SwiftUI view with TestConfig guards

CheerCenterTests/VideoAnalysisTests/
└── VideoPlayerViewModelTests.swift         # Comprehensive ViewModel tests
```

### Generated Files Include

✅ **ViewModel** - @MainActor, ViewState, loadData/refresh methods, Combine setup
✅ **View** - TestConfig guards, @FetchRequest template, loading/error UI, navigation, toolbar
✅ **Tests** - Initialization, loading state, refresh, error handling tests

### Key Features

**ViewModel:**
- `@Published var viewState = ViewState()` for loading/error states
- Async/await loadData() with ViewState.withLoading
- Combine cancellables setup
- Service injection ready

**View:**
- **TestConfig guards** for @FetchRequest (prevents test crashes)
- Loading/content/error state management
- NavigationView with toolbar
- Refreshable modifier
- Alert for errors
- Task lifecycle management
- Preview setup

**Tests:**
- SharedTestCoreDataStack setup
- Combine publisher testing
- Loading state verification
- Error scenario testing

### Manual Steps After Generation

1. **Add to DependencyContainer** (if needed):
   ```swift
   lazy var videoPlayerViewModel: VideoPlayerViewModel = {
       VideoPlayerViewModel()
   }()
   ```

2. **Implement ViewModel**:
   - Add @Published properties
   - Inject services in init
   - Implement loadData() logic
   - Add business methods

3. **Implement View**:
   - Add @FetchRequest with TestConfig guard (if needed)
   - Build contentView UI
   - Wire actions to ViewModel

4. **Complete tests** with specific scenarios

5. **Run tests**: `xcodebuild test -only-testing:CheerCenterTests/VideoPlayerViewModelTests`

6. **Run SwiftLint**: `swiftlint --fix`

---

## 📝 Skill 4: add-form

**Creates CRUD form with all standard patterns**

### Usage
```bash
cd .claude-skills
./add-form.sh <EntityName> <FeatureName> [FormType]

# Examples
./add-form.sh Video VideoAnalysis Add
./add-form.sh Video VideoAnalysis Edit
```

### What It Generates

```
CheerCenter/Features/VideoAnalysis/Views/
└── AddVideoView.swift (or EditVideoView.swift)
    - Form with validation & error handling
    - Duplicate detection
    - Loading states
    - Focus management
    - Async Core Data operations
```

### Generated Files Include

✅ **Form State** - @State properties, isLoading, errorMessage, showingError
✅ **Validation** - Empty check, duplicate detection, custom validation hooks
✅ **Error Handling** - Alert presentation, error messages
✅ **Loading UI** - Disabled form during save, loading indicators
✅ **Focus Management** - @FocusState enum for field navigation
✅ **Core Data Operations** - Async/await context.perform with proper error handling
✅ **Mode-Specific Logic** - Add creates new entity, Edit updates existing
✅ **Success Callback** - onSave closure for parent view coordination

### Key Features

**Add Mode:**
- Empty form initialization
- Create new entity on save
- Duplicate check across all entities

**Edit Mode:**
- Pre-populates form fields from existing entity
- Updates entity on save
- Duplicate check excluding current entity
- Pass entity via init parameter

**Both Modes:**
- Trim whitespace from input
- Validate before save
- Async Core Data operations in background
- Loading state during save
- Error alert on failure
- Dismiss on success
- Cancel button with confirmation

### Manual Steps After Generation

1. **Customize form fields** in generated file:
   - Add @State properties for additional fields
   - Update `mainSection` with TextField/Picker/Toggle
   - Add to `Field` enum for focus management
   - Pre-populate in init for Edit mode

2. **Add validation logic**:
   - Update `canSubmit` computed property
   - Add custom validation in `save<Entity>()` method

3. **Set Core Data properties**:
   - Add property assignments in `create<Entity>()`
   - Add property updates in `update<Entity>()` (Edit only)

4. **Present form from parent view**:
   ```swift
   // Add mode
   .sheet(isPresented: $showingAddVideo) {
       AddVideoView(onSave: { video in
           // Handle successful save
       })
   }

   // Edit mode
   .sheet(isPresented: $showingEditVideo) {
       EditVideoView(video: selectedVideo, onSave: { _ in
           // Handle successful update
       })
   }
   ```

5. **Ensure Core Data entity exists** with:
   - id: UUID
   - name: String
   - createdDate: Date
   - (Custom attributes)

6. **Run SwiftLint**: `swiftlint --fix`

### Example Customization

```swift
// Add more @State properties
@State private var description: String = ""
@State private var duration: Double = 0
@State private var isPublic: Bool = false

// Update Field enum
private enum Field: Hashable {
    case name
    case description
}

// Add to mainSection
TextField("Description", text: $description, axis: .vertical)
    .focused($focusedField, equals: .description)
    .lineLimit(3...6)

Slider(value: $duration, in: 0...300, step: 5) {
    Text("Duration: \(Int(duration)) seconds")
}

Toggle("Public", isOn: $isPublic)

// Update validation in canSubmit
guard duration > 0 else { return false }

// Pre-populate in init (Edit mode)
self._description = State(initialValue: video.videoDescription ?? "")
self._duration = State(initialValue: video.duration)
self._isPublic = State(initialValue: video.isPublic)

// Set properties in create/update methods
video.videoDescription = description
video.duration = duration
video.isPublic = isPublic
```

---

## 🏗️ Common Workflows

### Creating a Complete New Feature

```bash
# 1. Create feature scaffold
./add-feature.sh Notifications

# 2. Create entity and service
./add-entity.sh Notification Notifications

# 3. Create additional ViewModels as needed
./add-viewmodel.sh NotificationList Notifications
./add-viewmodel.sh NotificationDetail Notifications

# 4. Add to DependencyContainer
# 5. Implement Core Data model in Xcode
# 6. Implement business logic
# 7. Run tests and SwiftLint
```

### Adding an Entity to Existing Feature

```bash
# If feature already exists, just add the entity
./add-entity.sh Video VideoAnalysis

# Then follow manual steps to add Core Data model
```

### Adding a New View to Existing Feature

```bash
# Add ViewModel + View bundle to existing feature
./add-viewmodel.sh VideoThumbnail VideoAnalysis

# Implement the specific UI and logic
```

---

## 🎯 Architectural Patterns Included

All generated code follows CheerCenter architecture:

### ✅ MVVM + Service Layer
- Clear separation between Views, ViewModels, Services
- ViewModels coordinate between UI and Services
- Services handle Core Data and business logic

### ✅ Dependency Injection
- DependencyContainer singleton pattern
- Lazy initialization
- Test injection support

### ✅ Threading Safety
- @MainActor on all ViewModels
- Background context operations in services
- No DispatchQueue.main.async in async contexts

### ✅ State Management
- ViewState pattern for loading/error states
- @Published properties for reactive updates
- Combine for state observation

### ✅ Test Isolation
- TestConfig guards prevent Core Data initialization
- SharedTestCoreDataStack for tests
- In-memory persistent store
- Proper setup/teardown

### ✅ Error Handling
- Domain-specific error types
- LocalizedError protocol
- Error propagation to ViewState

### ✅ Code Quality
- SwiftLint compliant
- Proper file headers
- Documentation comments
- Given_When_Then test naming

---

## 📝 Tips & Best Practices

### When to Use Each Skill

**add-feature**: Starting a completely new feature area
**add-entity**: Adding a new Core Data model to any feature
**add-viewmodel**: Adding a new screen/component to existing feature

### Naming Conventions

- **Feature names**: PascalCase, descriptive (e.g., `VideoAnalysis`, `PushNotifications`)
- **Entity names**: Singular, PascalCase (e.g., `Video`, `Notification`)
- **ViewModel names**: Descriptive, PascalCase (e.g., `VideoPlayer`, `NotificationList`)

### After Generation Checklist

- [ ] Add lazy properties to DependencyContainer
- [ ] Create Core Data entity in .xcdatamodeld (for add-entity)
- [ ] Generate NSManagedObject subclass (for add-entity)
- [ ] Implement TODO comments in generated files
- [ ] Run SwiftLint and fix violations
- [ ] Run tests to verify setup
- [ ] Commit generated scaffold before implementing logic

### Common Pitfalls to Avoid

❌ **Forgetting DependencyContainer registration**
✅ Always add lazy properties for new services/ViewModels

❌ **Skipping TestConfig guards on @FetchRequest**
✅ Generated views include proper guards - keep them!

❌ **Not running tests after generation**
✅ Verify scaffold compiles and tests pass before implementing

❌ **Hardcoding dependencies**
✅ Use dependency injection through init parameters

---

## 🔧 Customization

These scripts are templates. Feel free to modify them for project-specific needs:

- **Add more protocols** to generated services
- **Include additional UI components** in views
- **Add more test cases** in test files
- **Customize file headers** with your preferences

---

## 📚 Related Documentation

- **CLAUDE.md** - Complete architecture guide
- **STYLE_GUIDE.md** - Coding standards
- **TEST_MODE_CONFIGURATION.md** - Test isolation system
- **.cursor/rules/** - AI assistant guidelines

---

## 🎉 Success!

These skills save you 30+ minutes per feature by:
- ✅ Ensuring architectural consistency
- ✅ Including all required patterns (TestConfig, ViewState, etc.)
- ✅ Preventing common mistakes
- ✅ Generating comprehensive test setup
- ✅ Following project conventions automatically

Happy coding! 🚀
