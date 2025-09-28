# Category System - CheerCenter

## Overview
The Category system provides a comprehensive skill classification framework for organizing and analyzing cheerleading skills within the CheerCenter application. This system enables coaches to track performance, plan routines, and analyze team capabilities by skill category.

## Core Categories

The system includes 6 main categories that align with official cheerleading scoring standards:

1. **Stunt** - Individual and group stunting skills
2. **Pyramid** - Multi-level pyramid formations
3. **Toss** - Toss skills and dismounts
4. **Jump** - Jump skills and combinations
5. **Standing Tumbling** - Tumbling skills from standing position
6. **Running Tumbling** - Tumbling skills with running approach

## Entity Structure

### Category Entity
```swift
class Category: NSManagedObject {
    @NSManaged var id: UUID
    @NSManaged var name: String
    @NSManaged var displayOrder: Int16
    @NSManaged var isMainCategory: Bool
    
    // Relationships
    @NSManaged var skills: NSSet? // One-to-many with Skill
    @NSManaged var routines: NSSet? // Many-to-many with Routine
    @NSManaged var sections: NSSet? // Many-to-many with Section
}
```

### Key Attributes
- **id**: Unique identifier for each category
- **name**: Category name (e.g., "Stunt", "Running Tumbling")
- **displayOrder**: Sort order for UI display (0-5 for main categories)
- **isMainCategory**: Boolean flag indicating if this is one of the 6 main categories

## Relationships

### 1. Skill → Category (Many-to-One)
- **Purpose**: Each skill belongs to exactly one category
- **Implementation**: `Skill.category` → `Category`
- **Business Rule**: Skills must be classified for proper organization and analysis

### 2. Routine → Category (Many-to-Many)
- **Purpose**: Routines can contain skills from multiple categories
- **Implementation**: `Routine.categories` ↔ `Category.routines`
- **Business Rule**: Enables routine analysis by category representation

### 3. Section → Category (Many-to-Many)
- **Purpose**: Sections can address multiple categories
- **Implementation**: `Section.categories` ↔ `Category.sections`
- **Business Rule**: Supports flexible section organization and planning

## CategoryService

The `CategoryService` manages all category-related operations:

### Core Methods
```swift
class CategoryService {
    static let shared = CategoryService()
    
    // Category Management
    func getAllCategories() -> [NSManagedObject]
    func getCategory(by name: String) -> NSManagedObject?
    func createCategory(name: String, displayOrder: Int16, isMainCategory: Bool) -> NSManagedObject?
    
    // Relationship Management
    func getCategoriesForRoutine(_ routine: NSManagedObject) -> [NSManagedObject]
    func getCategoriesForSection(_ section: NSManagedObject) -> [NSManagedObject]
    func addCategoryToRoutine(_ category: NSManagedObject, routine: NSManagedObject)
    func addCategoryToSection(_ category: NSManagedObject, section: NSManagedObject)
    
    // Skill Analysis
    func getSkillsForCategory(_ category: NSManagedObject) -> [NSManagedObject]
}
```

### Automatic Category Creation
The service automatically ensures the 6 main categories exist:
```swift
private func ensureMainCategoriesExist() {
    let existingCategories = getAllCategories()
    if existingCategories.isEmpty {
        createMainCategories()
    }
}
```

## UI Integration

### Category Selection
Views provide category selection through picker interfaces:
```swift
Picker("Category", selection: $selectedCategory) {
    Text("All Categories")
        .tag(nil as NSManagedObject?)
    ForEach(availableCategories, id: \.objectID) { category in
        Text(category.value(forKey: "name") as? String ?? "Unknown")
            .tag(category as NSManagedObject?)
    }
}
```

### Smart Category Detection
The system automatically suggests categories based on context:
- **Section Names**: "Running Tumbling" section → Running Tumbling category
- **Skill Types**: Stunt skills → Stunt category
- **Routine Analysis**: Analyze existing skills to suggest categories

## Analytics and Reporting

### Category-Based Analysis
The system enables comprehensive analysis by category:

#### Routine Analysis
- **Category Coverage**: Track which categories are represented in a routine
- **Skill Distribution**: Analyze skill distribution across categories
- **Gap Analysis**: Identify missing categories in routine

#### Performance Analytics
- **Hit Rate by Category**: Calculate performance success rates per category
- **Category Trends**: Track performance improvements over time
- **Athlete Strengths**: Identify athlete strengths by category

#### Section Planning
- **Category Focus**: Plan sections around specific categories
- **Balanced Routines**: Ensure routine covers all required categories
- **Progressive Difficulty**: Organize categories by difficulty progression

## Data Flow Examples

### Adding a Skill with Category
1. User selects skill from official database
2. System suggests category based on skill type
3. User confirms or changes category selection
4. Skill is created with category relationship
5. Routine and section category relationships are updated

### Routine Analysis
1. System loads routine and associated skills
2. Categories are determined from skill relationships
3. Analysis is performed by category
4. Results are displayed in category-based reports

### Performance Tracking
1. Practice session records skill performances
2. Skills are grouped by their categories
3. Performance metrics are calculated per category
4. Category-based insights are generated

## Business Benefits

### 1. **Structured Organization**
- Clear classification system for all skills
- Consistent organization across the application
- Easy navigation and skill discovery

### 2. **Enhanced Analytics**
- Performance analysis by skill type
- Routine composition analysis
- Team capability assessment by category

### 3. **Improved Planning**
- Section organization by category focus
- Routine balance verification
- Progressive skill development tracking

### 4. **Scoring Integration**
- Alignment with official scoring categories
- Easy integration with scoring systems
- Consistent category definitions

## Technical Implementation

### Core Data Model
- **Entity**: Category with proper attributes and relationships
- **Migration**: Automatic lightweight migration for existing data
- **Validation**: Proper relationship constraints and validation rules

### Service Layer
- **CategoryService**: Centralized category management
- **Caching**: Efficient category data caching
- **Background Operations**: Heavy operations on background queues

### View Layer
- **Category Pickers**: Consistent UI for category selection
- **Category Displays**: Clear category information in skill lists
- **Analytics Views**: Category-based performance visualization

## Future Enhancements

### Potential Extensions
1. **Subcategories**: More granular skill classification
2. **Custom Categories**: User-defined category types
3. **Category Scoring**: Category-specific scoring rules
4. **Advanced Analytics**: Machine learning-based category insights

### Integration Opportunities
1. **Official Scoring**: Direct integration with scoring systems
2. **Video Analysis**: Category-based video tagging
3. **Progress Tracking**: Long-term category development tracking
4. **Team Comparison**: Category-based team performance comparison

This category system provides a robust foundation for organizing, analyzing, and managing cheerleading skills while maintaining flexibility for future enhancements and integrations.
