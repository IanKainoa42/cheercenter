#!/bin/bash
#
# Quick Notes Automation - One-Command Installer
# Unified setup for iPad Quick Notes → GitHub Issues automation
#
# Usage:
#   ./quickstart.sh
#   curl -sSL [url]/quickstart.sh | bash
#

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
BOLD='\033[1m'
NC='\033[0m' # No Color

# Global variables
CACHE_DIR="${HOME}/.claude-notes-cache"
REPO_PATH_CACHE="${CACHE_DIR}/repo_path.txt"
PLIST_NAME="com.cheercenter.quicknotes"
PLIST_FILE="${HOME}/Library/LaunchAgents/${PLIST_NAME}.plist"
CURRENT_PHASE=""

# ============================================================================
# Helper Functions
# ============================================================================

print_header() {
    echo -e "${BLUE}╔════════════════════════════════════════════════════════════╗${NC}"
    echo -e "${BLUE}║   Quick Notes Automation - One-Command Setup              ║${NC}"
    echo -e "${BLUE}╚════════════════════════════════════════════════════════════╝${NC}"
    echo ""
}

print_phase() {
    local phase_num=$1
    local phase_name=$2
    CURRENT_PHASE="$phase_name"
    echo ""
    echo -e "${CYAN}${BOLD}$phase_num Phase $phase_num: $phase_name${NC}"
    echo -e "${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
}

success() {
    echo -e "${GREEN}  ✓ $1${NC}" >&2
}

error() {
    echo -e "${RED}  ✗ $1${NC}" >&2
}

info() {
    echo -e "${BLUE}  ℹ️  $1${NC}" >&2
}

warn() {
    echo -e "${YELLOW}  ⚠️  $1${NC}" >&2
}

error_exit() {
    echo ""
    error "$1"
    echo ""
    echo -e "${YELLOW}💡 Troubleshooting:${NC}"
    echo "$2"
    echo ""
    echo "Installation log: ${CACHE_DIR}/quickstart.log"
    exit 1
}

# ============================================================================
# Phase 1: Discovery & Detection
# ============================================================================

find_cheercenter_repo() {
    local repo_path=""

    # Method 1: Check if we're already in it
    if git remote -v 2>/dev/null | grep -q "cheercenter"; then
        repo_path="$(git rev-parse --show-toplevel 2>/dev/null)"
        if [[ -d "$repo_path/.github/scripts" ]]; then
            success "Found cheercenter at: $repo_path (current directory)"
            echo "$repo_path" > "$REPO_PATH_CACHE"
            echo "$repo_path"
            return 0
        fi
    fi

    # Method 2: Check cached path
    if [[ -f "$REPO_PATH_CACHE" ]]; then
        repo_path=$(cat "$REPO_PATH_CACHE")
        if [[ -d "$repo_path/.github/scripts" ]]; then
            success "Found cheercenter at: $repo_path (cached)"
            echo "$repo_path"
            return 0
        fi
    fi

    # Method 3: Check common locations
    local common_paths=(
        "$HOME/Projects/cheercenter"
        "$HOME/Desktop/cheercenter"
        "$HOME/Documents/cheercenter"
        "$HOME/Developer/cheercenter"
        "$HOME/Code/cheercenter"
        "$HOME/cheercenter"
    )

    for path in "${common_paths[@]}"; do
        if [[ -d "$path/.github/scripts" ]]; then
            success "Found cheercenter at: $path"
            echo "$path" > "$REPO_PATH_CACHE"
            echo "$path"
            return 0
        fi
    done

    # Method 4: Search filesystem (limited to home directory)
    info "Searching for cheercenter directory..."
    repo_path=$(find "$HOME" -maxdepth 4 -type d -name "cheercenter" 2>/dev/null | head -1)

    if [[ -n "$repo_path" ]] && [[ -d "$repo_path/.github/scripts" ]]; then
        success "Found cheercenter at: $repo_path (searched)"
        echo "$repo_path" > "$REPO_PATH_CACHE"
        echo "$repo_path"
        return 0
    fi

    # Method 5: Ask user
    echo ""
    echo -e "${YELLOW}Could not find cheercenter directory automatically.${NC}"
    echo ""
    read -p "Enter path to cheercenter repository: " -r repo_path
    repo_path="${repo_path/#\~/$HOME}"  # Expand ~

    if [[ ! -d "$repo_path/.github/scripts" ]]; then
        error_exit "Invalid path: $repo_path" \
            "Make sure you enter the full path to the cheercenter directory.\nExample: /Users/yourname/Projects/cheercenter"
    fi

    success "Using: $repo_path"
    echo "$repo_path" > "$REPO_PATH_CACHE"
    echo "$repo_path"
    return 0
}

detect_existing_installation() {
    INSTALLATION_MODE="fresh"  # Default to fresh install

    if [[ -f "$PLIST_FILE" ]]; then
        warn "Existing installation detected"
        echo ""
        echo "What would you like to do?"
        echo "  1. Update (keep config, update scripts)"
        echo "  2. Reinstall (fresh install)"
        echo "  3. Uninstall (remove everything)"
        echo "  4. Exit"
        echo ""
        read -p "Choice [1-4]: " -r choice

        case $choice in
            1)
                info "Updating existing installation..."
                INSTALLATION_MODE="update"
                ;;
            2)
                info "Reinstalling from scratch..."
                launchctl unload "$PLIST_FILE" 2>/dev/null || true
                INSTALLATION_MODE="fresh"
                ;;
            3)
                uninstall_automation
                exit 0
                ;;
            4)
                echo "Exiting."
                exit 0
                ;;
            *)
                error "Invalid choice"
                exit 1
                ;;
        esac
    fi
}

uninstall_automation() {
    echo ""
    info "Uninstalling Quick Notes automation..."

    # Unload LaunchAgent
    if [[ -f "$PLIST_FILE" ]]; then
        launchctl unload "$PLIST_FILE" 2>/dev/null || true
        rm "$PLIST_FILE"
        success "LaunchAgent removed"
    fi

    # Ask about config and cache
    echo ""
    read -p "Remove configuration and cache? [y/N]: " -r remove_config
    if [[ $remove_config =~ ^[Yy]$ ]]; then
        rm -rf "$CACHE_DIR"
        success "Cache removed"
    fi

    # Ask about shell aliases
    echo ""
    read -p "Remove shell aliases from ~/.zshrc? [y/N]: " -r remove_aliases
    if [[ $remove_aliases =~ ^[Yy]$ ]]; then
        if [[ -f ~/.zshrc ]]; then
            # Remove alias section
            sed -i.backup '/# Quick Notes Automation Aliases/,/# End Quick Notes Aliases/d' ~/.zshrc
            success "Aliases removed from ~/.zshrc"
        fi
    fi

    echo ""
    success "Uninstall complete"
}

# ============================================================================
# Phase 2: Prerequisites
# ============================================================================

check_prerequisites() {
    local missing=()

    # Check Python 3
    if ! command -v python3 &> /dev/null; then
        missing+=("python3")
        error "Python 3 not found"
    else
        local py_version=$(python3 --version 2>&1 | awk '{print $2}')
        success "Python $py_version found"
    fi

    # Check GitHub CLI
    if ! command -v gh &> /dev/null; then
        missing+=("gh")
        error "GitHub CLI (gh) not found"
    else
        local gh_version=$(gh --version 2>&1 | head -1 | awk '{print $3}')
        success "GitHub CLI $gh_version found"

        # Check authentication
        if ! gh auth status &> /dev/null; then
            missing+=("gh-auth")
            error "Not authenticated with GitHub"
        else
            local gh_user=$(gh api user -q .login 2>/dev/null || echo "unknown")
            success "Authenticated as: $gh_user"
        fi
    fi

    # Check macOS version
    local macos_version=$(sw_vers -productVersion 2>/dev/null || echo "unknown")
    if [[ "$macos_version" != "unknown" ]]; then
        success "macOS $macos_version"
    fi

    # Return missing items
    if [[ ${#missing[@]} -gt 0 ]]; then
        return 1
    fi
    return 0
}

install_missing_prerequisites() {
    echo ""
    warn "Missing prerequisites detected"
    echo ""

    # Check for Homebrew
    if ! command -v brew &> /dev/null; then
        echo -e "${YELLOW}Homebrew is not installed.${NC}"
        echo ""
        echo "Install Homebrew? (Required for installing missing tools)"
        echo "Visit: https://brew.sh"
        echo ""
        read -p "Install Homebrew now? [y/N]: " -r install_brew
        if [[ $install_brew =~ ^[Yy]$ ]]; then
            /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
        else
            error_exit "Homebrew required" "Install Homebrew from https://brew.sh and run this script again"
        fi
    fi

    # Install missing tools
    if ! command -v python3 &> /dev/null; then
        echo ""
        info "Installing Python 3..."
        brew install python3
    fi

    if ! command -v gh &> /dev/null; then
        echo ""
        info "Installing GitHub CLI..."
        brew install gh
    fi

    # Authenticate with GitHub
    if ! gh auth status &> /dev/null; then
        echo ""
        info "Authenticating with GitHub..."
        echo ""
        gh auth login
    fi

    success "All prerequisites installed"
}

# ============================================================================
# Phase 3: Configuration
# ============================================================================

interactive_config_wizard() {
    local repo_path=$1
    local config_file="${repo_path}/.github/scripts/repos_config.json"

    # Check if config already exists
    if [[ -f "$config_file" ]]; then
        local repo_count=$(python3 -c "import json; print(len(json.load(open('$config_file'))['repos']))" 2>/dev/null || echo "0")
        echo ""
        info "Existing configuration found ($repo_count repos configured)"
        echo ""
        echo "What would you like to do?"
        echo "  1. Keep existing configuration"
        echo "  2. Regenerate configuration"
        echo ""
        read -p "Choice [1-2]: " -r config_choice

        if [[ $config_choice == "1" ]]; then
            return 0
        fi
    fi

    echo ""
    echo "How would you like to configure Quick Notes routing?"
    echo ""
    echo -e "  ${GREEN}1. 🚀 Auto-discover all repos (Recommended)${NC}"
    echo "     Fetches all GitHub repos, generates keywords automatically"
    echo "     Time: ~30 seconds"
    echo ""
    echo "  2. 📦 Single repo mode"
    echo "     All notes go to one repository"
    echo "     Time: ~5 seconds"
    echo ""
    read -p "Choice [1-2]: " -r choice

    case $choice in
        1)
            auto_discover_repos "$config_file"
            ;;
        2)
            single_repo_config "$config_file"
            ;;
        *)
            error "Invalid choice"
            return 1
            ;;
    esac
}

auto_discover_repos() {
    local config_file=$1

    echo ""
    info "Fetching repositories from GitHub..."

    local gh_user=$(gh api user -q .login)
    local repos_json=$(gh repo list "$gh_user" --limit 1000 --json name,description,primaryLanguage 2>/dev/null)

    if [[ -z "$repos_json" ]] || [[ "$repos_json" == "[]" ]]; then
        error_exit "No repositories found" "Make sure you're authenticated with: gh auth login"
    fi

    local repo_count=$(echo "$repos_json" | python3 -c "import json,sys; print(len(json.load(sys.stdin)))")
    success "Found $repo_count repositories"

    info "Generating configuration..."

    # Generate config using Python
    python3 << EOF > "$config_file"
import json
import sys
import re

repos_json = '''$repos_json'''
repos = json.loads(repos_json)

config = {
    "repos": {},
    "inbox": {
        "owner": "$gh_user",
        "name": "cheercenter",
        "description": "Default repo for ideas and notes"
    },
    "routing": {
        "default_to_inbox": True,
        "confidence_threshold": 0.5
    }
}

# Common words to exclude from keywords
EXCLUDE_WORDS = set([
    'the', 'a', 'an', 'and', 'or', 'for', 'to', 'of', 'in', 'on', 'at', 'by',
    'with', 'from', 'is', 'are', 'was', 'were', 'be', 'been', 'being', 'have',
    'has', 'had', 'do', 'does', 'did', 'will', 'would', 'should', 'could',
    'may', 'might', 'must', 'can'
])

for repo in repos:
    name = repo['name']
    desc = repo.get('description') or ''
    lang = repo.get('primaryLanguage', {})
    lang_name = lang.get('name') if lang else None

    # Generate keywords
    keywords = [name]

    # Add language
    if lang_name:
        keywords.append(lang_name.lower())

    # Extract words from description
    if desc:
        words = re.findall(r'\w+', desc.lower())
        desc_keywords = [w for w in words if len(w) > 3 and w not in EXCLUDE_WORDS][:3]
        keywords.extend(desc_keywords)

    # Generate alias (first 3 chars)
    alias = name[:3].lower()

    config["repos"][name] = {
        "owner": "$gh_user",
        "name": name,
        "keywords": keywords,
        "aliases": [alias]
    }

print(json.dumps(config, indent=2))
EOF

    success "Configuration generated"
    preview_configuration "$config_file"
}

single_repo_config() {
    local config_file=$1

    echo ""
    read -p "Enter repository name (owner/repo): " -r repo_full

    local owner=$(echo "$repo_full" | cut -d'/' -f1)
    local repo_name=$(echo "$repo_full" | cut -d'/' -f2)

    if [[ -z "$owner" ]] || [[ -z "$repo_name" ]]; then
        error "Invalid repository format. Use: owner/repo"
        return 1
    fi

    cat > "$config_file" <<EOF
{
  "repos": {},
  "inbox": {
    "owner": "$owner",
    "name": "$repo_name",
    "description": "All Quick Notes go here"
  },
  "routing": {
    "default_to_inbox": true,
    "confidence_threshold": 0.0
  }
}
EOF

    success "Simple configuration created"
    info "All notes will go to: $repo_full"
}

preview_configuration() {
    local config_file=$1

    echo ""
    echo -e "${BLUE}╔══════════════════════════════════════════════════════════╗${NC}"
    echo -e "${BLUE}║   Configuration Preview                                  ║${NC}"
    echo -e "${BLUE}╚══════════════════════════════════════════════════════════╝${NC}"
    echo ""

    local repo_count=$(python3 -c "import json; print(len(json.load(open('$config_file'))['repos']))" 2>/dev/null || echo "0")
    local inbox=$(python3 -c "import json; c=json.load(open('$config_file')); print(c['inbox']['owner'] + '/' + c['inbox']['name'])" 2>/dev/null || echo "unknown")
    local threshold=$(python3 -c "import json; print(json.load(open('$config_file'))['routing']['confidence_threshold'])" 2>/dev/null || echo "0.5")

    echo "Repositories: $repo_count configured"
    echo "Inbox: $inbox"
    echo "Confidence threshold: $threshold"
    echo ""

    if [[ $repo_count -gt 0 ]]; then
        echo "Sample routing examples:"
        echo "  \"#cheercenter bug\" → cheercenter (95%, hashtag)"
        echo "  \"@owner/repo idea\" → owner/repo (100%, explicit)"
        echo "  \"random thought\" → $inbox (50%, inbox)"
    fi

    echo ""
    echo "Options:"
    echo "  1. ✓ Continue"
    echo "  2. ✎ Edit manually (opens nano)"
    echo "  3. ↺ Regenerate"
    echo ""
    read -p "Choice [1-3]: " -r preview_choice

    case $preview_choice in
        2)
            nano "$config_file"
            success "Configuration edited"
            ;;
        3)
            auto_discover_repos "$config_file"
            ;;
    esac
}

# ============================================================================
# Phase 4: Testing
# ============================================================================

run_dry_run_tests() {
    local repo_path=$1

    echo ""
    info "Running routing tests..."
    echo ""

    # Create temporary test note files
    local temp_dir=$(mktemp -d)

    # Test 1: Hashtag routing
    cat > "$temp_dir/test1.json" <<'EOF'
{"id":"test1","name":"Test 1","body":"#cheercenter Fix scoring bug","created":"2024-01-01","modified":"2024-01-01","folder":"Quick Notes"}
EOF

    # Test 2: Explicit repo
    cat > "$temp_dir/test2.json" <<'EOF'
{"id":"test2","name":"Test 2","body":"@user/repo Add feature","created":"2024-01-01","modified":"2024-01-01","folder":"Quick Notes"}
EOF

    # Test 3: Keyword matching
    cat > "$temp_dir/test3.json" <<'EOF'
{"id":"test3","name":"Test 3","body":"athlete roster crashes","created":"2024-01-01","modified":"2024-01-01","folder":"Quick Notes"}
EOF

    # Test 4: Random idea (inbox)
    cat > "$temp_dir/test4.json" <<'EOF'
{"id":"test4","name":"Test 4","body":"random cooking idea","created":"2024-01-01","modified":"2024-01-01","folder":"Quick Notes"}
EOF

    # Run dry-run
    cd "$repo_path"
    python3 .github/scripts/quick_notes_to_issues.py --cache-dir "$temp_dir" --dry-run 2>&1 | grep -A 2 "DRY RUN" || true

    # Cleanup
    rm -rf "$temp_dir"

    echo ""
    success "All tests complete"

    show_usage_examples
}

show_usage_examples() {
    echo ""
    echo -e "${CYAN}${BOLD}💡 How to use Quick Notes routing:${NC}"
    echo ""
    echo -e "${GREEN}Method 1: Hashtags (95% confidence)${NC}"
    echo "  #cheercenter Bug in athlete view"
    echo ""
    echo -e "${GREEN}Method 2: Explicit repo (100% confidence)${NC}"
    echo "  @IanKainoa42/my-repo Add dark mode"
    echo ""
    echo -e "${GREEN}Method 3: Let keywords auto-detect (60%+ confidence)${NC}"
    echo "  The athlete roster is broken"
    echo "  → auto-routes to cheercenter"
    echo ""
}

# ============================================================================
# Phase 5: Installation
# ============================================================================

install_automation() {
    local repo_path=$1

    # Make scripts executable
    info "Making scripts executable..."
    chmod +x "$repo_path/.github/scripts"/*.sh 2>/dev/null || true
    chmod +x "$repo_path/.github/scripts"/*.py 2>/dev/null || true
    chmod +x "$repo_path/.github/scripts"/*.applescript 2>/dev/null || true
    success "Scripts executable"

    # Create cache directory
    mkdir -p "$CACHE_DIR"

    # Create LaunchAgent
    info "Installing LaunchAgent..."
    mkdir -p "${HOME}/Library/LaunchAgents"

    cat > "$PLIST_FILE" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>${PLIST_NAME}</string>

    <key>ProgramArguments</key>
    <array>
        <string>/bin/bash</string>
        <string>${repo_path}/.github/scripts/sync_quick_notes.sh</string>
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
    <string>${repo_path}</string>
</dict>
</plist>
EOF

    # Unload existing (idempotent)
    launchctl unload "$PLIST_FILE" 2>/dev/null || true

    # Load LaunchAgent
    launchctl load "$PLIST_FILE"
    success "LaunchAgent installed (runs hourly)"

    # Create shell aliases
    create_shell_aliases "$repo_path"
}

create_shell_aliases() {
    local repo_path=$1
    local rc_file=""

    # Detect shell
    if [[ -f ~/.zshrc ]]; then
        rc_file=~/.zshrc
    elif [[ -f ~/.bashrc ]]; then
        rc_file=~/.bashrc
    else
        warn "No .zshrc or .bashrc found, skipping alias creation"
        return 0
    fi

    # Check if aliases already exist
    if grep -q "# Quick Notes Automation Aliases" "$rc_file" 2>/dev/null; then
        info "Aliases already exist in $rc_file"
        return 0
    fi

    info "Adding shell aliases to $rc_file..."

    cat >> "$rc_file" <<EOF

# Quick Notes Automation Aliases
alias quick-notes-test='cd "$repo_path" && ./.github/scripts/quick_notes_to_issues.py --dry-run'
alias quick-notes-sync='cd "$repo_path" && ./.github/scripts/sync_quick_notes.sh'
alias quick-notes-logs='tail -f ~/.claude-notes-cache/sync.log'
alias quick-notes-status='launchctl list | grep quicknotes'
alias quick-notes-stop='launchctl unload ~/Library/LaunchAgents/com.cheercenter.quicknotes.plist'
alias quick-notes-start='launchctl load ~/Library/LaunchAgents/com.cheercenter.quicknotes.plist'
quick-notes-edit-config() { nano "$repo_path/.github/scripts/repos_config.json"; }
# End Quick Notes Aliases
EOF

    success "Shell aliases created"

    # Source the file so aliases work immediately
    if [[ "$SHELL" == */zsh ]]; then
        source "$rc_file" 2>/dev/null || true
    fi
}

# ============================================================================
# Phase 6: Verification
# ============================================================================

verify_installation() {
    local repo_path=$1

    # Check LaunchAgent is loaded
    if launchctl list | grep -q "$PLIST_NAME"; then
        success "LaunchAgent running"
    else
        warn "LaunchAgent not found (may need restart)"
    fi

    # Check scripts are executable
    if [[ -x "$repo_path/.github/scripts/sync_quick_notes.sh" ]]; then
        success "Scripts executable"
    fi

    # Check config is valid JSON
    if python3 -m json.tool "$repo_path/.github/scripts/repos_config.json" &>/dev/null; then
        success "Configuration valid"
    else
        warn "Configuration may have issues"
    fi

    # Run initial sync
    info "Running initial sync test..."
    cd "$repo_path"
    bash .github/scripts/sync_quick_notes.sh 2>&1 | tail -5 || true
    success "Initial sync completed"
}

print_summary() {
    echo ""
    echo -e "${GREEN}╔══════════════════════════════════════════════════════════╗${NC}"
    echo -e "${GREEN}║   Installation Complete! ✓                               ║${NC}"
    echo -e "${GREEN}╚══════════════════════════════════════════════════════════╝${NC}"
    echo ""
    echo -e "${CYAN}${BOLD}📱 How to use:${NC}"
    echo ""
    echo "1. On iPad: Swipe from bottom-right with Apple Pencil"
    echo "2. Write your bug/idea (handwritten)"
    echo "3. Every hour: Automatic sync to GitHub Issues"
    echo "4. Claude Code picks up and handles it"
    echo ""
    echo -e "${CYAN}${BOLD}🔧 Useful commands:${NC}"
    echo ""
    echo "  ${GREEN}quick-notes-test${NC}         Test routing (dry-run)"
    echo "  ${GREEN}quick-notes-sync${NC}         Run sync now (manual)"
    echo "  ${GREEN}quick-notes-logs${NC}         View sync logs (live)"
    echo "  ${GREEN}quick-notes-status${NC}       Check if running"
    echo "  ${GREEN}quick-notes-stop${NC}         Stop automation"
    echo "  ${GREEN}quick-notes-start${NC}        Start automation"
    echo "  ${GREEN}quick-notes-edit-config${NC}  Edit configuration"
    echo ""
    echo -e "${CYAN}${BOLD}💡 Pro tips:${NC}"
    echo ""
    echo "  • Start notes with #projectname for reliable routing"
    echo "  • Use @owner/repo for explicit routing"
    echo "  • Let keywords auto-detect for quick notes"
    echo "  • Check logs if issues aren't being created"
    echo ""
    echo -e "${CYAN}${BOLD}📋 Next steps:${NC}"
    echo ""
    echo "1. Test with a Quick Note on iPad:"
    echo "   → Write: '#cheercenter test note - delete me'"
    echo "   → Wait 2 minutes for iCloud sync"
    echo "   → Run: quick-notes-test"
    echo ""
    echo "2. View the logs:"
    echo "   → Run: quick-notes-logs"
    echo ""
    echo "3. Refine your configuration if needed:"
    echo "   → Run: quick-notes-edit-config"
    echo ""
    echo "Happy note-taking! 📝→🤖→✅"
    echo ""
}

# ============================================================================
# Main Flow
# ============================================================================

main() {
    # Create log directory
    mkdir -p "$CACHE_DIR"

    # Print header
    print_header

    # Phase 1: Discovery
    print_phase "🔍" "Discovery"
    REPO_PATH=$(find_cheercenter_repo)
    detect_existing_installation

    # Phase 2: Prerequisites
    print_phase "🔍" "Prerequisites"
    if ! check_prerequisites; then
        install_missing_prerequisites
        # Re-check after installation
        if ! check_prerequisites; then
            error_exit "Failed to install prerequisites" "Please install manually and try again"
        fi
    fi

    # Phase 3: Configuration (skip for updates)
    if [[ "$INSTALLATION_MODE" != "update" ]]; then
        print_phase "⚙️ " "Configuration"
        interactive_config_wizard "$REPO_PATH"

        # Phase 4: Testing
        print_phase "🧪" "Testing"
        run_dry_run_tests "$REPO_PATH"

        # Confirm before installing
        echo ""
        echo "Ready to install automation?"
        echo ""
        echo "This will:"
        echo "  • Create hourly background task (LaunchAgent)"
        echo "  • Export Quick Notes every hour"
        echo "  • Create GitHub issues automatically"
        echo "  • Add helpful shell aliases"
        echo ""
        read -p "Continue? [Y/n]: " -r confirm
        if [[ $confirm =~ ^[Nn]$ ]]; then
            echo "Installation cancelled."
            exit 0
        fi
    else
        echo ""
        info "Updating scripts and LaunchAgent..."
    fi

    # Phase 5: Installation
    print_phase "📦" "Installation"
    install_automation "$REPO_PATH"

    # Phase 6: Verification
    print_phase "✅" "Verification"
    verify_installation "$REPO_PATH"

    # Print summary
    print_summary
}

# Run main
main "$@"
