#!/bin/bash
#
# Easy multi-repo setup for Quick Notes automation
# This script will discover all your repos and set everything up
#

set -e

BLUE='\033[0;34m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${BLUE}╔════════════════════════════════════════════════════════════╗${NC}"
echo -e "${BLUE}║      Quick Notes Multi-Repo Setup                         ║${NC}"
echo -e "${BLUE}╚════════════════════════════════════════════════════════════╝${NC}"
echo ""

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_FILE="${SCRIPT_DIR}/repos_config.json"

# Check prerequisites
echo -e "${BLUE}Checking prerequisites...${NC}"

if ! command -v gh &> /dev/null; then
    echo -e "${YELLOW}❌ GitHub CLI (gh) not found${NC}"
    echo "Install with: brew install gh"
    exit 1
fi

if ! gh auth status &> /dev/null; then
    echo -e "${YELLOW}❌ Not authenticated with GitHub${NC}"
    echo "Run: gh auth login"
    exit 1
fi

CURRENT_USER=$(gh api user -q .login)
echo -e "${GREEN}✓ Authenticated as: $CURRENT_USER${NC}"
echo ""

# Ask user what they want to do
echo -e "${YELLOW}What would you like to do?${NC}"
echo "1. Auto-generate config for ALL my repos (recommended)"
echo "2. Use simple config (all notes go to one 'inbox' repo)"
echo "3. I'll configure manually later"
echo ""
read -p "Choice [1-3]: " CHOICE

case $CHOICE in
    1)
        echo ""
        echo -e "${BLUE}Fetching all your repositories...${NC}"

        REPOS=$(gh repo list $CURRENT_USER --limit 1000 --json name,description,primaryLanguage,isPrivate)
        REPO_COUNT=$(echo "$REPOS" | jq '. | length')

        echo -e "${GREEN}✓ Found $REPO_COUNT repositories${NC}"
        echo ""

        echo -e "${YELLOW}Generating configuration...${NC}"

        # Generate config
        cat > "$CONFIG_FILE" <<'EOF'
{
  "repos": {
EOF

        FIRST=true
        echo "$REPOS" | jq -c '.[]' | while read -r repo; do
            NAME=$(echo "$repo" | jq -r .name)
            DESC=$(echo "$repo" | jq -r .description // "")
            LANG=$(echo "$repo" | jq -r .primaryLanguage.name // "")

            if [ "$FIRST" = false ]; then
                echo "," >> "$CONFIG_FILE"
            fi
            FIRST=false

            # Generate alias
            ALIAS=$(echo "$NAME" | cut -c1-3 | tr '[:upper:]' '[:lower:]')

            # Build keywords array
            KEYWORDS="\"$NAME\""
            [ ! -z "$LANG" ] && KEYWORDS="$KEYWORDS, \"$(echo $LANG | tr '[:upper:]' '[:lower:]')\""

            # Add description words
            if [ ! -z "$DESC" ]; then
                DESC_WORDS=$(echo "$DESC" | tr '[:upper:]' '[:lower:]' | grep -oE '\w+' | grep -vE '^(the|a|an|and|or|for|to|of|in|on|at|by|with)$' | head -3)
                for word in $DESC_WORDS; do
                    [ ${#word} -gt 3 ] && KEYWORDS="$KEYWORDS, \"$word\""
                done
            fi

            cat >> "$CONFIG_FILE" <<REPO
    "$NAME": {
      "owner": "$CURRENT_USER",
      "name": "$NAME",
      "keywords": [$KEYWORDS],
      "aliases": ["$ALIAS"]
    }REPO
        done

        cat >> "$CONFIG_FILE" <<EOF

  },
  "inbox": {
    "owner": "$CURRENT_USER",
    "name": "ideas-inbox",
    "description": "Random ideas that don't match any project. Create this repo or change to an existing one."
  },
  "routing": {
    "default_to_inbox": true,
    "confidence_threshold": 0.5
  }
}
EOF

        echo -e "${GREEN}✓ Configuration generated!${NC}"
        ;;

    2)
        echo ""
        read -p "Enter the repo name for ALL notes to go to: " INBOX_REPO

        cat > "$CONFIG_FILE" <<EOF
{
  "repos": {},
  "inbox": {
    "owner": "$CURRENT_USER",
    "name": "$INBOX_REPO",
    "description": "All Quick Notes go here"
  },
  "routing": {
    "default_to_inbox": true,
    "confidence_threshold": 0.0
  }
}
EOF

        echo -e "${GREEN}✓ Simple configuration created!${NC}"
        echo -e "${YELLOW}All notes will go to: $CURRENT_USER/$INBOX_REPO${NC}"
        ;;

    3)
        echo ""
        echo -e "${YELLOW}Keeping existing config. Edit manually:${NC}"
        echo "$CONFIG_FILE"
        ;;

    *)
        echo "Invalid choice"
        exit 1
        ;;
esac

echo ""
echo -e "${GREEN}╔════════════════════════════════════════════════════════════╗${NC}"
echo -e "${GREEN}║                  Configuration Complete!                   ║${NC}"
echo -e "${GREEN}╚════════════════════════════════════════════════════════════╝${NC}"
echo ""
echo -e "${YELLOW}Next steps:${NC}"
echo ""
echo "1. Review/edit configuration:"
echo "   nano $CONFIG_FILE"
echo ""
echo "2. Test the routing:"
echo "   ${SCRIPT_DIR}/quick_notes_to_issues.py --dry-run"
echo ""
echo "3. Install the automation:"
echo "   ${SCRIPT_DIR}/install_quick_notes_automation.sh"
echo ""
echo -e "${BLUE}💡 Pro tips:${NC}"
echo "- Edit config to add better keywords for each project"
echo "- Use #hashtags or @owner/repo in notes for explicit routing"
echo "- Lower confidence_threshold for more auto-routing"
echo "- Higher confidence_threshold for safer routing (more to inbox)"
echo ""
