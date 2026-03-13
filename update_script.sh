#!/bin/bash
cat << 'INNER_EOF' > patch.diff
--- CheerCenter/Core/Services/Skills/SkillCRUDService.swift	2023-10-04 12:00:00.000000000 -0400
+++ CheerCenter/Core/Services/Skills/SkillCRUDService.swift	2023-10-04 12:05:00.000000000 -0400
@@ -6,6 +6,9 @@
 /// Handles skill creation, deletion, and basic updates
 class SkillCRUDService: BaseCoreDataService {
+    // Cache for categories to prevent redundant database queries during batch updates
+    private var categoryCache: [String: SkillCategory] = [:]
+
     // MARK: - Initialization

     override init(context: NSManagedObjectContext) {
@@ -51,34 +54,7 @@

                 // Assign category if provided
                 if let categoryName = categoryName {
-                    let request: NSFetchRequest<SkillCategory> = SkillCategory.fetchRequest()
-                    request.predicate = NSPredicate(format: "name == %@", categoryName)
-
-                    do {
-                        let results = try context.fetch(request)
-                        if let category = results.first {
-                            skill.category = category
-                        } else {
-                            // If not found, create a new one to ensure the relationship is maintained
-                            // This allows isStuntOrTossSkill to check the category name string
-                            let newCategory = SkillCategory(context: context)
-                            newCategory.id = UUID()
-                            newCategory.name = categoryName
-                            newCategory.displayOrder = 0
-                            newCategory.isMainCategory = false
-                            skill.category = newCategory
-                        }
-                    } catch {
-                        AppLogger.error(
-                            "Failed to fetch SkillCategory '\(categoryName)': \(error.localizedDescription)",
-                            category: .coreData)
-                        // Create new category as fallback to prevent breaking the operation
-                        let newCategory = SkillCategory(context: context)
-                        newCategory.id = UUID()
-                        newCategory.name = categoryName
-                        newCategory.displayOrder = 0
-                        newCategory.isMainCategory = false
-                        skill.category = newCategory
-                    }
+                    skill.category = self.getOrCreateCategory(named: categoryName)
                 }
             }

@@ -106,32 +82,7 @@

                 // Assign category if provided
                 if let categoryName = categoryName {
-                    let request: NSFetchRequest<SkillCategory> = SkillCategory.fetchRequest()
-                    request.predicate = NSPredicate(format: "name == %@", categoryName)
-
-                    do {
-                        let results = try context.fetch(request)
-                        if let category = results.first {
-                            skill.category = category
-                        } else {
-                            // If not found, create a new one to ensure the relationship is maintained
-                            let newCategory = SkillCategory(context: context)
-                            newCategory.id = UUID()
-                            newCategory.name = categoryName
-                            newCategory.displayOrder = 0
-                            newCategory.isMainCategory = false
-                            skill.category = newCategory
-                        }
-                    } catch {
-                        AppLogger.error(
-                            "Failed to fetch SkillCategory '\(categoryName)': \(error.localizedDescription)",
-                            category: .coreData)
-                        // Create new category as fallback to prevent breaking the operation
-                        let newCategory = SkillCategory(context: context)
-                        newCategory.id = UUID()
-                        newCategory.name = categoryName
-                        newCategory.displayOrder = 0
-                        newCategory.isMainCategory = false
-                        skill.category = newCategory
-                    }
+                    skill.category = self.getOrCreateCategory(named: categoryName)
                 }
             }
             try saveContext()
@@ -172,6 +123,45 @@

     // MARK: - Helper Methods

+    /// Gets a cached category or fetches/creates it to prevent redundant database queries
+    private func getOrCreateCategory(named categoryName: String) -> SkillCategory {
+        // 1. Check local cache first
+        if let cachedCategory = categoryCache[categoryName] {
+            return cachedCategory
+        }
+
+        // 2. Fetch from database
+        let request: NSFetchRequest<SkillCategory> = SkillCategory.fetchRequest()
+        request.predicate = NSPredicate(format: "name == %@", categoryName)
+
+        do {
+            let results = try context.fetch(request)
+            if let category = results.first {
+                categoryCache[categoryName] = category
+                return category
+            } else {
+                // 3. Create if it doesn't exist
+                let newCategory = SkillCategory(context: context)
+                newCategory.id = UUID()
+                newCategory.name = categoryName
+                newCategory.displayOrder = 0
+                newCategory.isMainCategory = false
+                categoryCache[categoryName] = newCategory
+                return newCategory
+            }
+        } catch {
+            AppLogger.error(
+                "Failed to fetch SkillCategory '\(categoryName)': \(error.localizedDescription)",
+                category: .coreData)
+            // Create new category as fallback to prevent breaking the operation
+            let newCategory = SkillCategory(context: context)
+            newCategory.id = UUID()
+            newCategory.name = categoryName
+            newCategory.displayOrder = 0
+            newCategory.isMainCategory = false
+            return newCategory
+        }
+    }
+
     /// Determine section type from section name
     private func determineSectionType(from sectionName: String) -> String {
INNER_EOF
patch -p0 < patch.diff
