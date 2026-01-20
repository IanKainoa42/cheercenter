# CLAUDE.md - Documentation

This file provides guidance to Claude Code (claude.ai/code) when working in this directory.

## Purpose

The `Documentation/` directory contains developer-focused documentation for architectural decisions, guidelines, and technical audits.

## Contents

### StateManagementGuidelines.md
Guidelines for managing state in SwiftUI views and ViewModels:
- When to use `@State` vs `@StateObject` vs `@ObservedObject`
- ViewModel state management patterns
- Core Data observation patterns

### RoutineScriptSyncLimitations.md
Documents known limitations with routine script synchronization:
- Edge cases and constraints
- Known issues and workarounds

### TypeSafetyAudit.md
Audit of type safety practices in the codebase:
- Force unwrap usage
- Optional handling patterns
- Areas for improvement

## Usage

Reference these documents when:
- Making architectural decisions about state management
- Working with routine synchronization features
- Reviewing or improving type safety

## Related Documentation

Additional documentation exists in:
- `/ObsidianVault/` - Detailed architecture documentation
- `/STYLE_GUIDE.md` - Coding standards
- `/TEST_MODE_CONFIGURATION.md` - Test isolation system
- `/.cursor/rules/` - AI assistant guidelines
