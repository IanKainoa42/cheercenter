#!/bin/bash
#
# Sync Quick Notes to GitHub Issues
# This script runs hourly to check for new Quick Notes and create GitHub issues
#

set -e

# Configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CACHE_DIR="${HOME}/.claude-notes-cache"
LOG_FILE="${CACHE_DIR}/sync.log"

# Ensure cache directory exists
mkdir -p "$CACHE_DIR"

# Log function
log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" | tee -a "$LOG_FILE"
}

log "=== Quick Notes Sync Started ==="

# Step 1: Export Quick Notes using AppleScript
log "Exporting Quick Notes..."
APPLESCRIPT="${SCRIPT_DIR}/export_quick_notes.applescript"

if [ ! -f "$APPLESCRIPT" ]; then
    log "ERROR: AppleScript not found at $APPLESCRIPT"
    exit 1
fi

# Make AppleScript executable
chmod +x "$APPLESCRIPT"

# Run AppleScript and capture number of new notes
NEW_NOTES_COUNT=$(osascript "$APPLESCRIPT" 2>&1 || echo "0")
log "Found $NEW_NOTES_COUNT new Quick Notes"

if [ "$NEW_NOTES_COUNT" = "0" ]; then
    log "No new notes to process. Exiting."
    exit 0
fi

# Step 2: Process notes and create GitHub issues
log "Processing notes and creating GitHub issues..."
PYTHON_SCRIPT="${SCRIPT_DIR}/quick_notes_to_issues.py"

if [ ! -f "$PYTHON_SCRIPT" ]; then
    log "ERROR: Python script not found at $PYTHON_SCRIPT"
    exit 1
fi

# Make Python script executable
chmod +x "$PYTHON_SCRIPT"

# Run Python script
python3 "$PYTHON_SCRIPT" --cache-dir "$CACHE_DIR" 2>&1 | tee -a "$LOG_FILE"

log "=== Quick Notes Sync Completed ==="

# Optional: Keep only last 100 lines of log
tail -n 100 "$LOG_FILE" > "${LOG_FILE}.tmp" && mv "${LOG_FILE}.tmp" "$LOG_FILE"
