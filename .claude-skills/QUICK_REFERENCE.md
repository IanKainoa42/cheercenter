# CheerCenter Skills - Quick Reference Card

## 🎯 Commands

```bash
cd .claude-skills

# Create complete feature module
./add-feature.sh <FeatureName>

# Create Core Data entity with service pipeline
./add-entity.sh <EntityName> <FeatureName>

# Create ViewModel + View + Tests
./add-viewmodel.sh <ViewModelName> <FeatureName>

# Create CRUD form (Add or Edit)
./add-form.sh <EntityName> <FeatureName> [Add|Edit]
```

---

## 📦 What Each Skill Generates

### add-feature
```
Features/{Feature}/
├── Models/
├── Services/{Feature}Service.swift
├── ViewModels/{Feature}ViewModel.swift
└── Views/{Feature}View.swift
Tests/{Feature}Tests/{Feature}ViewModelTests.swift
```

### add-entity
```
Core/Data/Models/{Entity}+Extensions.swift
Features/{Feature}/Services/
├── {Entity}ServiceProtocol.swift
├── {Entity}Error.swift
└── {Entity}Service.swift
Tests/{Feature}Tests/{Entity}ServiceTests.swift
```

### add-viewmodel
```
Features/{Feature}/ViewModels/{ViewModel}ViewModel.swift
Features/{Feature}/Views/{ViewModel}View.swift
Tests/{Feature}Tests/{ViewModel}ViewModelTests.swift
```

### add-form
```
Features/{Feature}/Views/Add{Entity}View.swift (or Edit{Entity}View.swift)
- Form state, validation, error handling
- Duplicate detection
- Loading states, focus management
- Async Core Data operations
```

---

## ✅ Post-Generation Checklist

### Always Do
- [ ] Add lazy properties to `DependencyContainer.swift`
- [ ] Run `swiftlint --fix`
- [ ] Verify tests pass
- [ ] Commit scaffold before implementing

### For add-entity Only
- [ ] Open `CheerCenter.xcdatamodeld` in Xcode
- [ ] Add entity with attributes (id, createdDate, + custom)
- [ ] Generate NSManagedObject subclass

### For add-viewmodel Only
- [ ] Add `@FetchRequest` if needed (keep TestConfig guard!)
- [ ] Build UI in `contentView`
- [ ] Wire actions to ViewModel methods

### For add-form Only
- [ ] Add @State properties for all form fields
- [ ] Update `mainSection` with form fields
- [ ] Add validation logic in `canSubmit`
- [ ] Set properties in `create<Entity>()` / `update<Entity>()`
- [ ] Present form with `.sheet()` modifier

---

## 🔧 DependencyContainer Registration

**Service:**
```swift
lazy var videoService: VideoService = {
    VideoService(context: persistenceController.container.viewContext)
}()
```

**ViewModel:**
```swift
lazy var videoPlayerViewModel: VideoPlayerViewModel = {
    VideoPlayerViewModel(service: videoService)
}()
```

---

## 🧪 Running Tests

```bash
# All tests
xcodebuild test -project CheerCenter.xcodeproj -scheme CheerCenter

# Specific test class
xcodebuild test -project CheerCenter.xcodeproj -scheme CheerCenter \
  -only-testing:CheerCenterTests/VideoServiceTests

# Single test method
xcodebuild test -project CheerCenter.xcodeproj -scheme CheerCenter \
  -only-testing:CheerCenterTests/VideoServiceTests/test_Given_When_Then
```

Or use VS Code: `Cmd+Shift+D` → "🧪 Run Tests" → `F5`

---

## 📐 Patterns Included

✅ @MainActor on ViewModels
✅ ViewState for loading/error
✅ TestConfig guards on @FetchRequest
✅ BaseCoreDataService inheritance
✅ Background context operations
✅ Domain-specific errors
✅ SharedTestCoreDataStack setup
✅ Given_When_Then test naming
✅ Proper file headers
✅ SwiftLint compliance

---

## 🚀 Example Workflow

```bash
# 1. Create feature
./add-feature.sh PushNotifications

# 2. Create entity
./add-entity.sh Notification PushNotifications

# 3. Add Core Data model in Xcode
#    - id: UUID
#    - createdDate: Date
#    - message: String
#    - isRead: Bool

# 4. Generate NSManagedObject subclass in Xcode

# 5. Add to DependencyContainer.swift

# 6. Create additional ViewModels
./add-viewmodel.sh NotificationList PushNotifications

# 7. Implement logic in generated files

# 8. Run tests
xcodebuild test -only-testing:CheerCenterTests/NotificationServiceTests

# 9. Run SwiftLint
swiftlint --fix

# 10. Commit!
```

---

## 💡 Pro Tips

- Use `add-feature` once per feature area
- Use `add-entity` for each Core Data model
- Use `add-viewmodel` for each screen/component
- Always commit scaffold separately from implementation
- Run tests after generation to catch issues early
- Keep TestConfig guards - they prevent test crashes!

---

**For full documentation, see README.md**
