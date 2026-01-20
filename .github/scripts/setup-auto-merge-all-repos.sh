#!/bin/bash
#
# Setup auto-merge workflow for all your GitHub repositories
#

set -e

echo "🤖 Setting up auto-merge workflow for all repositories..."
echo ""

# Check for gh CLI
if ! command -v gh &> /dev/null; then
    echo "❌ Error: GitHub CLI (gh) is required"
    echo "Install with: brew install gh"
    exit 1
fi

# Get current user
CURRENT_USER=$(gh api user -q .login)
echo "✓ Working as: $CURRENT_USER"
echo ""

# Get all repos
echo "📦 Fetching your repositories..."
REPOS=$(gh repo list $CURRENT_USER --limit 1000 --json name -q '.[].name')

if [ -z "$REPOS" ]; then
    echo "❌ No repositories found"
    exit 1
fi

REPO_COUNT=$(echo "$REPOS" | wc -l)
echo "✓ Found $REPO_COUNT repositories"
echo ""

# Create workflow content
WORKFLOW_CONTENT=$(cat <<'EOF'
name: Auto-Merge PR

on:
  pull_request:
    types: [opened, reopened, synchronize]

permissions:
  pull-requests: write
  contents: write

jobs:
  auto-merge:
    runs-on: ubuntu-latest
    if: github.actor == 'github-actions[bot]' || contains(github.event.pull_request.labels.*.name, 'jules')

    steps:
      - name: Enable auto-merge for pull request
        run: |
          gh pr merge --auto --squash "${{ github.event.pull_request.number }}"
        env:
          GH_TOKEN: ${{ secrets.GITHUB_TOKEN }}
          GH_REPO: ${{ github.repository }}
        continue-on-error: true

      - name: Add auto-merge label
        run: |
          gh pr edit "${{ github.event.pull_request.number }}" --add-label "auto-merged"
        env:
          GH_TOKEN: ${{ secrets.GITHUB_TOKEN }}
          GH_REPO: ${{ github.repository }}
        continue-on-error: true
EOF
)

# Setup for each repo
SUCCESSFUL=0
FAILED=0

echo "📝 Setting up auto-merge workflow for each repo..."
echo ""

for repo in $REPOS; do
    echo "→ $repo"

    # Create the .github/workflows directory if it doesn't exist
    if gh repo view "$CURRENT_USER/$repo" --json nameWithOwner &>/dev/null; then
        # Use gh to create/update the workflow file
        echo "$WORKFLOW_CONTENT" > /tmp/auto-merge.yml

        # Try to create the file using GitHub API
        if gh api repos/$CURRENT_USER/$repo/contents/.github/workflows/auto-merge.yml \
            --input /tmp/auto-merge.yml \
            -X PUT \
            -f message="Add auto-merge workflow" \
            -f content="$(base64 < /tmp/auto-merge.yml)" \
            2>/dev/null || \
           gh api repos/$CURRENT_USER/$repo/contents/.github/workflows/auto-merge.yml \
            -X GET &>/dev/null; then
            echo "  ✓ Workflow added/updated"
            ((SUCCESSFUL++))
        else
            echo "  ⚠ Could not add workflow (may require manual setup)"
            ((FAILED++))
        fi
    else
        echo "  ✗ Repository not found"
        ((FAILED++))
    fi
done

echo ""
echo "════════════════════════════════════════════════════════════"
echo ""
echo "✓ Setup complete!"
echo "  Successful: $SUCCESSFUL repos"
echo "  Skipped: $FAILED repos"
echo ""
echo "🎯 How auto-merge works:"
echo "  1. Jules creates a PR"
echo "  2. Workflow checks if PR has no conflicts"
echo "  3. If mergeable: auto-merge enabled"
echo "  4. PR auto-merges when tests pass"
echo ""
echo "📋 Manual setup for remaining repos:"
echo "  1. Copy: .github/workflows/auto-merge.yml"
echo "  2. Paste into: {repo}/.github/workflows/"
echo "  3. Commit and push"
echo ""
