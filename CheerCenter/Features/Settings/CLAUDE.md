# CLAUDE.md - Settings Feature

This file provides guidance to Claude Code (claude.ai/code) when working in this directory.

## Purpose

The Settings feature handles app configuration and user preferences.

## Current Status

This feature is currently empty/minimal. Settings functionality may be distributed elsewhere or pending implementation.

## Planned Functionality

When implementing settings, consider:
- Team-level preferences
- User preferences (if multi-user)
- Display preferences
- Notification settings
- Data export/import options

## Implementation Notes

When adding settings:
1. Create `SettingsViewModel.swift` conforming to `BaseViewModel`
2. Create `SettingsView.swift` for the main settings UI
3. Consider using `UserDefaults` or Core Data for persistence
4. Follow existing patterns from other features
