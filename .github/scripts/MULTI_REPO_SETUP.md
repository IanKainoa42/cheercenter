# Multi-Repo Quick Setup

You have many GitHub repos and want Quick Notes to route to the right one automatically.

## 🚀 **NEW: One-Command Setup (Recommended)**

```bash
# Just run the quickstart script - it does everything!
./.github/scripts/quickstart.sh
```

**What it does:**
- ✓ Finds cheercenter automatically (no cd needed!)
- ✓ Checks/installs prerequisites (Python, gh CLI)
- ✓ Auto-discovers all your GitHub repos
- ✓ Generates configuration with smart keywords
- ✓ Tests routing before installing
- ✓ Installs hourly automation
- ✓ Creates convenient shell aliases

**Done in ~2 minutes!** ✅

---

## 📝 Alternative: Manual Setup (3 commands)

If you prefer to run steps separately:

```bash
# 1. Make scripts executable
chmod +x .github/scripts/*.sh .github/scripts/*.py .github/scripts/*.applescript

# 2. Auto-discover all your repos and generate config
./.github/scripts/setup_multi_repo.sh

# 3. Install the automation
./.github/scripts/install_quick_notes_automation.sh
```

---

## 📝 How to Use

### Method 1: Hashtags (Recommended)
```
#cheercenter
Bug in scoring screen
Crashes when tapping calculate
```

### Method 2: Explicit Repo
```
@IanKainoa42/my-other-project
Add dark mode feature
Users are requesting it
```

### Method 3: Let Keywords Auto-Detect
```
The athlete roster view is broken
Can't add new team members to stunts
```
→ Auto-routes to cheercenter (detects: athlete, team, stunts)

### Method 4: Random Ideas (Goes to Inbox)
```
Idea for a meal planning app
Suggests recipes from fridge inventory
```
→ Goes to your "inbox" repo for later triage

---

## ⚙️ Configuration Options

Edit `.github/scripts/repos_config.json`:

### Option A: Auto-generated (all repos)

Run `./setup_multi_repo.sh` → Choose option 1

Automatically includes all your repos with basic keywords.

**Pros:**
- ✅ Works immediately
- ✅ Every repo is included
- ✅ Can refine keywords later

**Cons:**
- ⚠️ Auto-generated keywords may not be perfect
- ⚠️ May need manual refinement for better routing

---

### Option B: Manual (specific repos only)

Edit `repos_config.json` manually:

```json
{
  "repos": {
    "project-1": {
      "owner": "IanKainoa42",
      "name": "project-1",
      "keywords": ["specific", "unique", "terms"],
      "aliases": ["p1"]
    },
    "project-2": {
      "owner": "IanKainoa42",
      "name": "project-2",
      "keywords": ["different", "keywords"],
      "aliases": ["p2"]
    }
  },
  "inbox": {
    "owner": "IanKainoa42",
    "name": "ideas-inbox"
  },
  "routing": {
    "default_to_inbox": true,
    "confidence_threshold": 0.6
  }
}
```

**Pros:**
- ✅ Perfect keyword matching
- ✅ Only includes active projects
- ✅ Better routing accuracy

**Cons:**
- ⚠️ Takes time to configure
- ⚠️ Must add new projects manually

---

### Option C: Simple (everything to one repo)

Run `./setup_multi_repo.sh` → Choose option 2

All notes go to one repo (no routing).

```json
{
  "repos": {},
  "inbox": {
    "owner": "IanKainoa42",
    "name": "your-main-repo"
  },
  "routing": {
    "default_to_inbox": true,
    "confidence_threshold": 0.0
  }
}
```

**Pros:**
- ✅ Simplest setup
- ✅ No routing confusion
- ✅ Good for single-project focus

**Cons:**
- ⚠️ All issues in one repo (need manual triage)
- ⚠️ No automatic organization

---

## 🎯 Routing Confidence Levels

Adjust `confidence_threshold` in config:

| Threshold | Behavior | Best For |
|-----------|----------|----------|
| **0.3** | Very aggressive routing | Many distinct projects with unique keywords |
| **0.5** | Balanced (default) | Most multi-repo setups |
| **0.7** | Conservative | Similar projects, want to avoid misrouting |
| **1.0** | Explicit only | Only route with @mentions or #hashtags |

Lower = More auto-routing (may misroute)
Higher = Safer routing (more goes to inbox)

---

## 🧪 Testing Your Setup

Before using it for real:

```bash
# Create a test Quick Note on iPad with:
"#cheercenter test note - delete me"

# Wait a minute for iCloud sync, then test:
./.github/scripts/quick_notes_to_issues.py --dry-run

# Output shows where it would route:
# DRY RUN - Would create issue:
# Repo: IanKainoa42/cheercenter (hashtag match, 95%)
```

---

## 📊 Monitoring & Maintenance

### View routing logs
```bash
tail -f ~/.claude-notes-cache/sync.log
```

### Check which issues were auto-routed
Look for GitHub issues with label: `auto-routed`

### Fix misrouted issues
1. Note which keywords triggered the wrong repo
2. Edit `repos_config.json` to add more specific keywords
3. Adjust `confidence_threshold` if needed

### Add new repos
Edit `repos_config.json` and add:
```json
"new-project": {
  "owner": "IanKainoa42",
  "name": "new-project",
  "keywords": ["keyword1", "keyword2"],
  "aliases": ["np"]
}
```

---

## 💡 Pro Tips

### 1. Use Hashtags for Reliability
Always start notes with `#projectname` for 95% confidence routing.

### 2. Create an Ideas Inbox Repo
Make a repo called `ideas-inbox` for random thoughts:
```bash
gh repo create ideas-inbox --public --description "Random ideas from Quick Notes"
```

### 3. Use Short Aliases
Configure short aliases for quick typing:
- `#cc` → cheercenter
- `#web` → website-project
- `#api` → api-service

### 4. Refine Keywords Over Time
When you see a misrouted issue:
1. Add the keyword that triggered it to the CORRECT repo
2. Remove generic keywords from the wrong repo

### 5. Low-Confidence Review
Periodically review issues with `needs-triage` label - these had <50% confidence.

---

## 🛠️ Troubleshooting

### All notes going to inbox
- **Cause:** Keywords too specific, or threshold too high
- **Fix:** Lower `confidence_threshold` to 0.4, or add more keywords

### Wrong repo routing
- **Cause:** Overlapping keywords between projects
- **Fix:** Use more specific keywords, or use hashtags

### Script not finding repos
- **Cause:** Not authenticated with `gh` CLI
- **Fix:** Run `gh auth login`

### Notes not syncing
- **Cause:** iCloud sync delay
- **Fix:** Wait 1-2 minutes, or open Notes app on Mac to force sync

---

## 📚 Full Documentation

- **[QUICK_NOTES_AUTOMATION.md](QUICK_NOTES_AUTOMATION.md)** - Complete setup guide
- **[REPO_ROUTING.md](REPO_ROUTING.md)** - Detailed routing documentation

---

## 🎉 You're Ready!

1. Write Quick Notes on iPad with `#hashtags`
2. System checks every hour
3. Issues created in correct repos automatically
4. Claude Code/Jules picks them up and handles them

**Happy note-taking!** 📝→🤖→✅
