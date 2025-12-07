#!/usr/bin/env swift

import Foundation

// Configuration
let targetExtensions = ["swift"]
let ignoredDirectories = [".git", "DerivedData", ".build"]

// Heuristic Replacements
let replacements = [
    // Property Access - Skill (most common)
    (
        pattern: #"(\w+)\.value\(forKey:\s*"name"\)\s*as\??\s*String(\s*\?\?\s*".*?")?"#,
        replacement: "$1.name"
    ),
    (pattern: #"(\w+)\.value\(forKey:\s*"id"\)\s*as\??\s*UUID"#, replacement: "$1.id"),
    (
        pattern: #"(\w+)\.value\(forKey:\s*"difficultyLevel"\)\s*as\??\s*Double"#,
        replacement: "$1.difficultyLevel"
    ),

    // Type Declarations - Variable Name Based
    (pattern: #"skill:\s*NSManagedObject"#, replacement: "skill: Skill"),
    (pattern: #"skills:\s*\[NSManagedObject\]"#, replacement: "skills: [Skill]"),
    (pattern: #"allSkills:\s*\[NSManagedObject\]"#, replacement: "allSkills: [Skill]"),
    (pattern: #"routine:\s*NSManagedObject"#, replacement: "routine: Routine"),

    // Category & Routine Property Access
    (
        pattern: #"(\w+)\.value\(forKey:\s*"sectionName"\)\s*as\??\s*String"#,
        replacement: "$1.sectionName"
    ),
    (
        pattern: #"(\w+)\.value\(forKey:\s*"sectionOrder"\)\s*as\??\s*Int16"#,
        replacement: "$1.sectionOrder"
    ),
    (pattern: #"category:\s*NSManagedObject"#, replacement: "category: Category"),
    (pattern: #"categories:\s*\[NSManagedObject\]"#, replacement: "categories: [Category]"),

    // Casts
    (pattern: #"as\?\s*Skill"#, replacement: ""),
    (pattern: #"as\?\s*Category"#, replacement: ""),
    (pattern: #"as\?\s*Routine"#, replacement: ""),
]

func processFile(at path: String) {
    do {
        let content = try String(contentsOfFile: path, encoding: .utf8)
        var newContent = content
        var modified = false

        for (pattern, replacement) in replacements {
            let regex = try NSRegularExpression(pattern: pattern, options: [])
            let range = NSRange(location: 0, length: newContent.utf16.count)

            if regex.firstMatch(in: newContent, options: [], range: range) != nil {
                newContent = regex.stringByReplacingMatches(
                    in: newContent, options: [], range: range, withTemplate: replacement)
                modified = true
            }
        }

        if modified {
            try newContent.write(toFile: path, atomically: true, encoding: .utf8)
            print("Modified: \(path)")
        } else {
            // print("No changes: \(path)")
        }
    } catch {
        print("Error processing \(path): \(error)")
    }
}

func scanDirectory(at path: String) {
    let fileManager = FileManager.default
    guard let enumerator = fileManager.enumerator(atPath: path) else { return }

    while let element = enumerator.nextObject() as? String {
        let fullPath = (path as NSString).appendingPathComponent(element)
        var isDirectory: ObjCBool = false

        if fileManager.fileExists(atPath: fullPath, isDirectory: &isDirectory) {
            if !isDirectory.boolValue
                && targetExtensions.contains((fullPath as NSString).pathExtension)
            {
                processFile(at: fullPath)
            }
        }
    }
}

// Arguments
let args = CommandLine.arguments
if args.count > 1 {
    let path = args[1]
    print("Scanning \(path)...")
    scanDirectory(at: path)
} else {
    print("Usage: ./auto_refactor.swift <directory_path>")
}
