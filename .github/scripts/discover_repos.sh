#!/bin/bash
#
# Discover all your GitHub repos and help you add them to repos_config.json
#

set -e

echo "🔍 Discovering your GitHub repositories..."
echo ""

# Check for gh CLI
if ! command -v gh &> /dev/null; then
    echo "❌ Error: GitHub CLI (gh) is required"
    echo "Install with: brew install gh"
    exit 1
fi

# Check if authenticated
if ! gh auth status &> /dev/null; then
    echo "❌ Error: Not authenticated with GitHub"
    echo "Run: gh auth login"
    exit 1
fi

# Get current user
CURRENT_USER=$(gh api user -q .login)
echo "✓ Authenticated as: $CURRENT_USER"
echo ""

# Fetch all repos
echo "📦 Fetching your repositories..."
REPOS=$(gh repo list $CURRENT_USER --limit 1000 --json name,description,primaryLanguage --jq '.[] | "\(.name)|\(.description // "No description")|\(.primaryLanguage.name // "Unknown")"')

if [ -z "$REPOS" ]; then
    echo "❌ No repositories found"
    exit 1
fi

# Count repos
REPO_COUNT=$(echo "$REPOS" | wc -l | tr -d ' ')
echo "✓ Found $REPO_COUNT repositories"
echo ""

# Generate config entries
echo "📝 Generating configuration entries..."
echo ""
echo "Copy and paste these into your repos_config.json 'repos' section:"
echo ""
echo "{"
echo "  \"repos\": {"

FIRST=true
while IFS='|' read -r name desc lang; do
    if [ "$FIRST" = true ]; then
        FIRST=false
    else
        echo ","
    fi

    # Generate alias (first 2-3 chars of repo name)
    ALIAS=$(echo "$name" | cut -c1-3 | tr '[:upper:]' '[:lower:]')

    # Generate keywords based on name, description, and language
    KEYWORDS="\"$name\""

    # Add language if known
    if [ "$lang" != "Unknown" ] && [ ! -z "$lang" ]; then
        KEYWORDS="$KEYWORDS, \"$(echo $lang | tr '[:upper:]' '[:lower:]')\""
    fi

    # Add words from description
    if [ "$desc" != "No description" ]; then
        # Extract important words from description (skip common words)
        DESC_WORDS=$(echo "$desc" | tr '[:upper:]' '[:lower:]' | grep -oE '\w+' | grep -vE '^(the|a|an|and|or|for|to|of|in|on|at|by|with|from|is|are|was|were|be|been|being|have|has|had|do|does|did|will|would|should|could|may|might|must|can)$' | head -5 | tr '\n' ' ')
        for word in $DESC_WORDS; do
            if [ ! -z "$word" ] && [ ${#word} -gt 3 ]; then
                KEYWORDS="$KEYWORDS, \"$word\""
            fi
        done
    fi

    cat <<EOF
    "$name": {
      "owner": "$CURRENT_USER",
      "name": "$name",
      "keywords": [$KEYWORDS],
      "aliases": ["$ALIAS"]
    }
EOF
done <<< "$REPOS"

echo ""
echo "  },"
echo "  \"inbox\": {"
echo "    \"owner\": \"$CURRENT_USER\","
echo "    \"name\": \"ideas-inbox\","
echo "    \"description\": \"Create this repo for random ideas, or change to an existing repo\""
echo "  },"
echo "  \"routing\": {"
echo "    \"default_to_inbox\": true,"
echo "    \"confidence_threshold\": 0.5"
echo "  }"
echo "}"
echo ""
echo "════════════════════════════════════════════════════════════"
echo ""
echo "📋 Next steps:"
echo "1. Copy the JSON above"
echo "2. Edit .github/scripts/repos_config.json"
echo "3. Replace the 'repos' section with your repos"
echo "4. Customize keywords for better routing"
echo "5. Set your preferred inbox repo"
echo ""
echo "💡 Tips:"
echo "- Add more specific keywords to each repo for better auto-routing"
echo "- Use short, memorable aliases (e.g., 'cc' for cheercenter)"
echo "- Test with: ./.github/scripts/quick_notes_to_issues.py --dry-run"
echo ""
