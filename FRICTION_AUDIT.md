# CheerCenter iOS App - Friction Audit Report

## Executive Summary
This audit focuses on the new "Practice Sessions" (formerly Run-Thru) flow and core navigation. The new flow introduces significant improvements but contains high-friction points in the critical "Live Recording" phase and inefficient data entry patterns in the "Detail Entry" phase.

## Friction Map

### 1. Live Recording Phase (Severity: CRITICAL)
**Location:** `RunThruLiveRecordingView.swift`
**Issue:** The live recording interface presents a flat, linear list of all attempted skills (often 50+).
**Friction:**
-   **Visual Search Time:** Users cannot quickly locate a specific skill while watching a live routine. The time cost (seconds) exceeds the window of opportunity (milliseconds) to flag a mistake.
-   **Cognitive Load:** Users must memorize the position of skills or scroll frantically.
**Recommendation:** Group skills by Routine Section (Stunts, Tumbling, etc.) with sticky headers to provide visual anchors.

### 2. Detail Entry Phase - Athlete Selection (Severity: HIGH)
**Location:** `RunThruDetailEntryView.swift`
**Issue:** Athlete selection uses a horizontal scroll view (`ScrollView(.horizontal)`).
**Friction:**
-   **Inefficiency:** For teams with 20-30 athletes, finding a specific athlete requires excessive horizontal scrolling.
-   **Hidden Options:** Athletes off-screen are not visible, reducing "glanceability".
**Recommendation:** Replace horizontal scrolling with a `LazyVGrid` or multi-column layout to show more athletes at once.

### 3. Terminology Inconsistency (Severity: MEDIUM)
**Location:** `PracticeTrackerView.swift`
**Issue:** The screen title is "Run-thrus" while the tab and domain language have shifted to "Practice Sessions".
**Friction:**
-   **Confusion:** Inconsistent terminology increases cognitive load for new users.
**Recommendation:** Update the navigation title to "Practice Sessions".

### 4. Setup Phase Density (Severity: MEDIUM)
**Location:** `RunThruSetupView.swift`
**Issue:** The setup screen is vertically dense, requiring scrolling to manage athletes and skills.
**Friction:**
-   **Hidden Actions:** "Select All" functionality for skills is tucked into a small icon in section headers.
-   **Feedback:** Selecting a "Quick Select" preset updates the state silently without visual confirmation of what changed.
**Recommendation:** Add toast feedback for presets and consider a wizard-style breakdown if density becomes unmanageable.

### 5. Detail Entry - Repetitive Input (Severity: MEDIUM)
**Location:** `RunThruDetailEntryView.swift`
**Issue:** If a user flags the same skill multiple times (e.g., 3 flags), they are presented with 3 separate, empty deduction forms.
**Friction:**
-   **Redundancy:** The user must enter "Who" and "What" for each flag separately, even if they are related (e.g., same stunt group fell twice).
**Recommendation:** Allow "Clone previous deduction" or default to the previously selected athlete/group for subsequent flags on the same skill.

## Structural Logic Issues

1.  **Linear Data Flow:** The `NewRunThruViewModel` assumes a strictly linear flow (Setup -> Recording -> Details -> Summary). If a user realizes they forgot to exclude an athlete *during* recording, they cannot easily go back without losing recording state.
2.  **Deferred Severity:** The "Flag" system defers the definition of severity (Major vs Minor) until the Detail phase. This simplifies recording but increases the memory burden on the user.

## Action Plan
1.  **Fix Terminology:** Rename "Run-thrus" to "Practice Sessions".
2.  **Optimize Live Recording:** Implement section-based grouping for skills.
3.  **Optimize Detail Entry:** Implement grid-based athlete selection.
