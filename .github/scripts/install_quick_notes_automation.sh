#!/bin/bash
#
# Install Quick Notes to GitHub Issues Automation
# This sets up hourly syncing of iPad Quick Notes to GitHub Issues
#

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}╔════════════════════════════════════════════════════════════╗${NC}"
echo -e "${BLUE}║   Quick Notes to GitHub Issues - Installation Script      ║${NC}"
echo -e "${BLUE}╚════════════════════════════════════════════════════════════╝${NC}"
echo ""

# Get script directory and repo path
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_PATH="$(cd "$SCRIPT_DIR/../.." && pwd)"
CACHE_DIR="${HOME}/.claude-notes-cache"
PLIST_NAME="com.cheercenter.quicknotes"
PLIST_FILE="${HOME}/Library/LaunchAgents/${PLIST_NAME}.plist"

echo -e "${YELLOW}Repository:${NC} $REPO_PATH"
echo -e "${YELLOW}Cache directory:${NC} $CACHE_DIR"
echo -e "${YELLOW}Launch Agent:${NC} $PLIST_FILE"
echo ""

# Check prerequisites
echo -e "${BLUE}Checking prerequisites...${NC}"

# Check for Python 3
if ! command -v python3 &> /dev/null; then
    echo -e "${RED}✗ Python 3 is required but not installed${NC}"
    exit 1
fi
echo -e "${GREEN}✓ Python 3 found${NC}"

# Check for GitHub CLI
if ! command -v gh &> /dev/null; then
    echo -e "${RED}✗ GitHub CLI (gh) is required but not installed${NC}"
    echo -e "${YELLOW}  Install with: brew install gh${NC}"
    exit 1
fi
echo -e "${GREEN}✓ GitHub CLI found${NC}"

# Check if authenticated with GitHub
if ! gh auth status &> /dev/null; then
    echo -e "${RED}✗ Not authenticated with GitHub${NC}"
    echo -e "${YELLOW}  Run: gh auth login${NC}"
    exit 1
fi
echo -e "${GREEN}✓ GitHub CLI authenticated${NC}"

echo ""

# Create cache directory
echo -e "${BLUE}Setting up cache directory...${NC}"
mkdir -p "$CACHE_DIR"
echo -e "${GREEN}✓ Cache directory created${NC}"

# Make scripts executable
echo -e "${BLUE}Making scripts executable...${NC}"
chmod +x "${SCRIPT_DIR}/export_quick_notes.applescript"
chmod +x "${SCRIPT_DIR}/quick_notes_to_issues.py"
chmod +x "${SCRIPT_DIR}/sync_quick_notes.sh"
echo -e "${GREEN}✓ Scripts are now executable${NC}"

# Create Launch Agent plist
echo -e "${BLUE}Creating Launch Agent...${NC}"

# Ensure LaunchAgents directory exists
mkdir -p "${HOME}/Library/LaunchAgents"

# Create plist with correct paths
cat > "$PLIST_FILE" << EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>${PLIST_NAME}</string>

    <key>ProgramArguments</key>
    <array>
        <string>/bin/bash</string>
        <string>${SCRIPT_DIR}/sync_quick_notes.sh</string>
    </array>

    <key>StartInterval</key>
    <integer>3600</integer>

    <key>RunAtLoad</key>
    <true/>

    <key>KeepAlive</key>
    <false/>

    <key>StandardOutPath</key>
    <string>${CACHE_DIR}/quicknotes-stdout.log</string>

    <key>StandardErrorPath</key>
    <string>${CACHE_DIR}/quicknotes-stderr.log</string>

    <key>EnvironmentVariables</key>
    <dict>
        <key>PATH</key>
        <string>/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin</string>
    </dict>

    <key>WorkingDirectory</key>
    <string>${REPO_PATH}</string>
</dict>
</plist>
EOF

echo -e "${GREEN}✓ Launch Agent plist created${NC}"

# Load the Launch Agent
echo -e "${BLUE}Loading Launch Agent...${NC}"

# Unload first if already loaded
launchctl unload "$PLIST_FILE" 2>/dev/null || true

# Load the new agent
launchctl load "$PLIST_FILE"
echo -e "${GREEN}✓ Launch Agent loaded${NC}"

echo ""
echo -e "${GREEN}╔════════════════════════════════════════════════════════════╗${NC}"
echo -e "${GREEN}║                  Installation Complete! ✓                  ║${NC}"
echo -e "${GREEN}╚════════════════════════════════════════════════════════════╝${NC}"
echo ""
echo -e "${YELLOW}Your Quick Notes will now be automatically synced every hour!${NC}"
echo ""
echo -e "${BLUE}How it works:${NC}"
echo "  1. Write a bug note on your iPad with Apple Pencil"
echo "  2. Every hour, the system checks for new Quick Notes"
echo "  3. Handwriting is converted to text (OCR)"
echo "  4. GitHub issues are created automatically"
echo "  5. Claude Code / Jules can pick up and fix the bugs"
echo ""
echo -e "${BLUE}Useful commands:${NC}"
echo "  • Test now:        ${SCRIPT_DIR}/sync_quick_notes.sh"
echo "  • View logs:       tail -f ${CACHE_DIR}/sync.log"
echo "  • Check status:    launchctl list | grep ${PLIST_NAME}"
echo "  • Stop service:    launchctl unload ${PLIST_FILE}"
echo "  • Start service:   launchctl load ${PLIST_FILE}"
echo ""
echo -e "${YELLOW}Running initial test...${NC}"

# Run initial sync
"${SCRIPT_DIR}/sync_quick_notes.sh"

echo ""
echo -e "${GREEN}Test complete! Check the output above for any issues.${NC}"
echo ""
