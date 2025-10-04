# CheerCenter App Architecture Vault

*Last Updated: 2025-10-04*

This Obsidian vault documents the architecture and interactions of the CheerCenter iOS app, a comprehensive cheerleading team management and routine scoring application.

## Overview

CheerCenter is a SwiftUI-based iOS app that helps cheerleading coaches manage teams, athletes, routines, and practice sessions while providing official USASF scoring calculations for competitive routines.

## Vault Structure

- **[[Current App State Summary]]** - **START HERE** - Current state and recent changes
- **[[App Architecture Overview]]** - High-level app structure and main components
- **[[Data Models and Core Data]]** - Entity relationships and data persistence
- **[[Category System]]** - Skill classification and category-based organization
- **[[View Layer Architecture]]** - SwiftUI views and their responsibilities
- **[[ViewModel Layer]]** - Business logic and state management
- **[[Service Layer]]** - Data services and external integrations
- **[[Scoring Engine]]** - Official USASF routine scoring system
- **[[Skill Counting Logic]]** - How skills are counted for scoring and analytics
- **[[Athlete Management and Skill Assignment]]** - How athletes are managed and assigned to skills
- **[[Multi-Attempt Assignment System]]** - Multi-attempt skills with dynamic stunt group creation
- **[[Navigation Flow]]** - How users move through the app
- **[[Data Flow Patterns]]** - How data moves between layers
- **[[Key Features]]** - Major app capabilities and workflows

## Quick Start

Start with [[Current App State Summary]] for the latest changes and current state, then explore [[App Architecture Overview]] to understand the big picture.

## Recent Updates (2025-10-04)

### Editor Unification and UX Improvements
- Replaced `FlexibleRoutineView` with `UnifiedRoutineEditorView` as the single routine editing hub
- Added `SectionsSidebarView` for clear section management with reorder and delete
- Introduced `InlineQuantityEditor` for faster multi-attempt quantity changes
- Consolidated assignment flows by skill type; reduced confusion and tap count

### Services and Utilities
- Added `SkillTypeService` for determining skill type and quantities
- Added `AppConstants` for centralized UI and domain constants
- Adopted shared button styles and view extensions for consistency

### Stability and Flow
- Improved skill addition flow and resolved a crash in edge cases
- Refined app initialization and loading experience

## App Purpose

CheerCenter serves as a comprehensive tool for cheerleading coaches to:
- Manage multiple teams and athletes
- Create and organize competitive routines with category-based organization
- Track practice sessions and skill development by category
- Calculate official USASF scores for routines
- Monitor team progress and performance with category-based analytics

The app follows MVVM architecture with Core Data for persistence and provides real-time scoring based on official cheerleading competition rules.
